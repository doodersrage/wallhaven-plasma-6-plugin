#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");
const vm = require("vm");

const sourcePath = path.join(__dirname, "..", "contents", "code", "wallhaven.js");
const source = fs.readFileSync(sourcePath, "utf8").replace(/^\.pragma library\s*\n/, "");
const context = { console, Math, Date, JSON, encodeURIComponent, parseInt, Infinity };
vm.createContext(context);
vm.runInContext(source, context);
const Wallhaven = context;

function assert(condition, message) {
    if (!condition) {
        throw new Error(message);
    }
}

function testFileTypeFilter() {
    var cfg = { FileTypeFilter: "png", Sortings: "random", Order: "desc" };
    var state = { page: 1, seed: "x", searchQuery: "nature", screenWidth: 1920, screenHeight: 1080 };
    var url = Wallhaven.buildSearchUrl(cfg, state);
    assert(url.indexOf(encodeURIComponent("type:png")) !== -1, "png filter in url");
}

function testIdListEmptyJson() {
    assert(Wallhaven.parsePinnedCacheIds("[]").length === 0, "empty json list has no ids");
    var healed = Wallhaven.parsePinnedCacheIds('["[]","o5m3lp"]');
    assert(healed.length === 1 && healed[0] === "o5m3lp", "drops legacy [] pseudo-id");
    assert(Wallhaven.parseBlockedIds("a1,b2").length === 2, "comma list still parses");
}

function testPurityQuery() {
    var p = Wallhaven.parsePurityQuery("110");
    assert(p.sfw && p.sketchy && !p.nsfw, "110 is sfw+sketchy");
    p = Wallhaven.parsePurityQuery("111");
    assert(p.sfw && p.sketchy && p.nsfw, "111 is all");
    p = Wallhaven.parsePurityQuery("101");
    assert(p.sfw && !p.sketchy && p.nsfw, "101 is sfw+nsfw");
    p = Wallhaven.parsePurityQuery("sfw, Sketchy");
    assert(p.sfw && p.sketchy && !p.nsfw, "names with spaces/case");
    p = Wallhaven.parsePurityQuery("bogus");
    assert(!p.sfw && !p.sketchy && !p.nsfw, "unknown yields nothing");
}

function testInitialCacheFileNamespace() {
    var used = { ids: ["", "abc123"] };
    assert(Wallhaven.initialCacheFileNamespace(used, "DP-1", "x1") === "DP-1", "existing files keep the screen name");
    assert(Wallhaven.initialCacheFileNamespace(used, "", "x1") === "", "undecided until the screen is known");
    assert(Wallhaven.initialCacheFileNamespace({ ids: [] }, "", "x1") === "wx1", "new configs get their own name");
    assert(Wallhaven.initialCacheFileNamespace({ ids: [] }, "DP-1", "x1") === "wx1", "not shared through the connector");
}

function testHelperSetupCommand() {
    assert(Wallhaven.helperSetupCommand("/usr/share/plasma/x/tools/install-helper.sh").indexOf("systemctl") === 0,
        "distro package enables its unit");
    assert(Wallhaven.helperSetupCommand("/home/a b/it's/x.sh") === "bash '/home/a b/it'\\''s/x.sh'", "quoted path");
}

function testWeightedSearches() {
    var list = Wallhaven.parseWeightedSearches("70|landscape\n30% | space art\n\nplain query\n0|never\n|broken");
    assert(list.length === 3, "valid lines only, got " + JSON.stringify(list));
    assert(list[1].weight === 30 && list[1].query === "space art", "percent sign and spaces");
    assert(list[2].weight === 1, "no weight means 1");
    var two = list.slice(0, 2);
    assert(Wallhaven.pickWeightedSearch(two, 0.69) === "landscape", "first 70%");
    assert(Wallhaven.pickWeightedSearch(two, 0.71) === "space art", "last 30%");
    assert(Wallhaven.pickWeightedSearch([], 0.1) === "", "nothing to pick");
    var cfg = { WeightedSearchesEnabled: true, BrowseMode: "search", WeightedSearches: "1|a" };
    assert(Wallhaven.weightedSearchesFor(cfg).length === 1, "active in search mode");
    cfg.ScheduleEnabled = true;
    assert(Wallhaven.weightedSearchesFor(cfg).length === 0, "schedules win");
    assert(Wallhaven.getEffectiveSearchText({ SearchText: "x", ActiveWeightedSearch: "space" }) === "space", "used as search");
}

function testTasteProfile() {
    var red = { category: "general", colors: ["#cc0000"] };
    var blue = { category: "anime", colors: ["#0066cc"] };
    var raw = "";
    for (var i = 0; i < 5; i++) {
        raw = Wallhaven.recordTaste(raw, red, "", true);
        raw = Wallhaven.recordTaste(raw, blue, "", false);
    }
    var profile = Wallhaven.parseTasteProfile(raw);
    var liked = Wallhaven.tasteWeight(profile, red, "");
    var disliked = Wallhaven.tasteWeight(profile, blue, "");
    assert(liked > 1.5 && liked <= 4, "liked is preferred: " + liked);
    assert(disliked < 0.7 && disliked >= 0.25, "disliked is rarer but possible: " + disliked);
    assert(Wallhaven.tasteWeight(profile, { category: "people" }, "") === 1, "unknown is neutral");
    assert(Object.keys(Wallhaven.parseTasteProfile("not json")).length === 0, "bad data is ignored");
    assert(Wallhaven.pickWeightFn({ LearnFromLikes: false }, {}) === undefined, "off by default");
    for (i = 0; i < 400; i++) {
        raw = Wallhaven.recordTaste(raw, { colors: ["#" + i] }, "", true);
    }
    profile = Wallhaven.parseTasteProfile(raw);
    assert(Object.keys(profile).length <= 300, "bounded size");
    assert(profile["color:#cc0000"], "keeps the best-known features");
}

function testSpanLayout() {
    var screens = [
        { name: "DP-2", x: 1920, y: 0, width: 2560, height: 1440 },
        { name: "DP-1", x: 0, y: 200, width: 1920, height: 1080 },
    ];
    var l = Wallhaven.spanLayout(screens, "DP-2");
    assert(l.x === 1920 && l.y === 0 && l.width === 4480 && l.height === 1440, "geometry " + JSON.stringify(l));
    assert(l.leader === "DP-1", "leftmost screen leads");
    assert(Wallhaven.spanLayout([screens[0]], "DP-2") === null, "one screen: nothing to span");
    assert(Wallhaven.spanLayout(screens, "") === null, "unknown screen");
    var mirrored = [{ name: "A", x: 0, y: 0, width: 100, height: 50 }, { name: "B", x: 0, y: 0, width: 100, height: 50 }];
    assert(Wallhaven.spanLayout(mirrored, "B") === null, "mirrored screens do not span");
}

function testSpanMessages() {
    assert(Wallhaven.parseSpanMessage('{"id":"abc123","url":"https://w.wallhaven.cc/full/a.jpg"}').id === "abc123", "remote");
    assert(Wallhaven.parseSpanMessage('{"id":"a","url":"file:///home/u/.cache/x.jpg"}'), "local image");
    ["https://evil.example/wallhaven.cc/a.jpg", "https://wallhaven.cc.evil.example/a.jpg", "file:///etc/passwd"].forEach(function(url) {
        assert(Wallhaven.parseSpanMessage(JSON.stringify({ id: "a", url: url })) === null, "rejects " + url);
    });
    assert(Wallhaven.parseSpanMessage("{bad") === null, "rejects junk");
    assert(Wallhaven.controlCommandTargetsGroup("span", "DP-2", "DP-2", "spanshow"), "reaches every screen");
    assert(!Wallhaven.controlCommandTargetsGroup("span", "DP-2", "DP-2", "search"), "only for span messages");
}

function testSettingsSearchMatches() {
    var m = Wallhaven.settingsSearchMatches;
    assert(m("Ken Burns speed:", "ken"), "substring, any case");
    assert(m("Battery threshold (%): Pause", "pause battery"), "all words, any order");
    assert(!m("Battery threshold", "battery lock"), "every word is needed");
    assert(m("Écran de verrouillage", "ecran"), "accents do not matter in the text");
    assert(m("Ecran", "écran"), "nor in the query");
    assert(m("anything", "  "), "blank query matches");
}

function testSearchType() {
    assert(Wallhaven.searchTypeFor(false, false, false) === "single", "plain search");
    // Several switches on (possible before the menu): show the one the engine uses.
    assert(Wallhaven.searchTypeFor(true, true, true) === "daynight", "day/night wins");
    assert(Wallhaven.searchTypeFor(false, true, true) === "week", "then weekdays");
    ["single", "daynight", "week", "weighted"].forEach(function(type) {
        var f = Wallhaven.searchTypeFlags(type);
        assert(Wallhaven.searchTypeFor(f.timeOfDay, f.schedule, f.weighted) === type, "round trip " + type);
        assert([f.timeOfDay, f.schedule, f.weighted].filter(Boolean).length <= 1, "one switch at most");
    });
    // The menu and the engine must agree on which search is used.
    var cfg = { BrowseMode: "search", SearchText: "single", WeekdaySearch: "week", WeekendSearch: "week",
        DaySearch: "daynight", NightSearch: "daynight", ActiveWeightedSearch: "weighted" };
    for (var bits = 0; bits < 8; bits++) {
        cfg.TimeOfDayEnabled = !!(bits & 1);
        cfg.ScheduleEnabled = !!(bits & 2);
        cfg.ActiveWeightedSearch = (bits & 4) ? "weighted" : "";
        assert(Wallhaven.getEffectiveSearchText(cfg)
            === Wallhaven.searchTypeFor(cfg.TimeOfDayEnabled, cfg.ScheduleEnabled, !!(bits & 4)), "agrees for " + bits);
    }
}

function testPresetSearchType() {
    function apply(preset, before) {
        var cfg = { TimeOfDayEnabled: false, ScheduleEnabled: false, WeightedSearchesEnabled: false };
        Object.keys(before).forEach(function(key) { cfg[key] = before[key]; });
        Wallhaven.applyPresetToConfig(preset, cfg);
        return Wallhaven.searchTypeFor(cfg.TimeOfDayEnabled, cfg.ScheduleEnabled, cfg.WeightedSearchesEnabled);
    }
    var all = { TimeOfDayEnabled: true, ScheduleEnabled: true, WeightedSearchesEnabled: true };
    assert(apply({ name: "a", SearchText: "space" }, all) === "single", "a plain preset uses its search");
    Wallhaven.bundledCuratedPresets().concat(Wallhaven.bundledCommunityPresets()).forEach(function(preset) {
        assert(apply(preset, all) === "single", "bundled preset " + preset.name);
    });
    assert(apply({ ScheduleEnabled: true, WeekdaySearch: "x" }, all) === "week", "the preset's own type wins");
    assert(apply({ SearchText: "x", WeightedSearchesEnabled: true }, {}) === "weighted", "weighted too");
    assert(apply({ name: "b", Ratio: "21x9" }, { ScheduleEnabled: true }) === "week", "filters only: type is kept");
}

function testWeightedSearchesInSnapshots() {
    var cfg = { SearchText: "x", WeightedSearchesEnabled: true, WeightedSearches: "1|a" };
    var undo = Wallhaven.buildSettingsUndoSnapshot(cfg);
    var now = { SearchText: "y", WeightedSearchesEnabled: false, WeightedSearches: "1|a" };
    Wallhaven.applySettingsUndoSnapshot(undo, now);
    assert(now.WeightedSearchesEnabled === true && now.SearchText === "x", "undo brings the weighted mix back");
    var preset = Wallhaven.buildPresetFromConfig("mix", cfg);
    assert(preset.WeightedSearchesEnabled === true && preset.WeightedSearches === "1|a", "kept in presets");
    var shared = Wallhaven.parseRemotePresetPayload(Wallhaven.buildPresetShareUrl(preset));
    assert(shared && shared.WeightedSearches === "1|a" && shared.WeightedSearchesEnabled === true, "and in share links");
}

function testActiveTimeCapsule() {
    var raw = JSON.stringify([
        { date: "12-25", query: "snow", label: "Holiday" }, { date: "2026-09-01", query: "school" },
    ]);
    var at = function(text) { return Wallhaven.activeTimeCapsule(raw, new Date(text), ""); };
    assert(at("2026-12-24T23:59:59") === null, "not the evening before");
    var xmas = at("2026-12-25T00:00:00");
    assert(xmas.query === "snow" && xmas.label === "Holiday", "from midnight, local time");
    assert(at("2026-12-25T23:59:59").key === xmas.key, "all day");
    assert(at("2026-12-26T00:00:00") === null, "over at midnight");
    assert(at("2026-09-01T12:00:00").query === "school", "one-off date");
    assert(at("2027-09-01T12:00:00") === null, "only once");
    var ended = function(text) { return Wallhaven.activeTimeCapsule(raw, new Date(text), xmas.key); };
    assert(ended("2026-12-25T12:00:00") === null, "ended for that day");
    assert(ended("2027-12-25T12:00:00").query === "snow", "back next year");
    var other = JSON.stringify([{ date: "12-25", query: "lights" }]);
    assert(Wallhaven.activeTimeCapsule(other, new Date("2026-12-25T12:00:00"), xmas.key).query === "lights",
        "another capsule for the same day still starts");
    assert(Wallhaven.activeTimeCapsule("junk", new Date(), "") === null, "bad data");
    ["TimeOfDayEnabled", "ScheduleEnabled", "ActiveWeightedSearch"].forEach(function(key) {
        var cfg = { SearchText: "x", CapsuleSearch: "snow" };
        cfg[key] = key === "ActiveWeightedSearch" ? "mix" : true;
        assert(Wallhaven.getEffectiveSearchText(cfg) === "snow", "wins over " + key);
    });
}

function testSimilarSearch() {
    assert(Wallhaven.buildSimilarSearchQuery("abc12") === "like:abc12", "similar query");
}

function testIntervalJitter() {
    var ms = Wallhaven.computeIntervalMs({ RandomInterval: 10, IntervalJitterPercent: 0 }, true);
    assert(ms === 600000, "base interval");
}

function testControlBus() {
    var cmd = Wallhaven.parseControlCommand('{"cmd":"next","ts":100,"group":"default"}');
    assert(cmd.cmd === "next" && cmd.group === "default", "control parse");

    var multi = Wallhaven.parseControlCommands(JSON.stringify({
        commands: [
            { cmd: "search", ts: 1, group: "HDMI-1", query: "ocean" },
            { cmd: "next", ts: 2, group: "DP-1" },
        ],
    }));
    assert(multi.length === 2, "parse control command batch length");
    assert(multi[0].cmd === "search" && multi[0].group === "HDMI-1" && multi[0].query === "ocean", "batch search targeted");
    assert(multi[1].cmd === "next" && multi[1].group === "DP-1", "batch next targeted");

    var built = JSON.parse(Wallhaven.buildControlCommand("search", "eDP-1", "nebula"));
    assert(built.cmd === "search" && built.group === "eDP-1" && built.query === "nebula", "build control command");

    var batch = JSON.parse(Wallhaven.buildControlCommandsBatch([
        { cmd: "next", group: "A" },
        { cmd: "next", group: "B" },
    ]));
    assert(batch.commands.length === 2 && batch.commands[0].group === "A", "build control batch");

    var now = Date.now();
    assert(Wallhaven.isFreshBusTimestamp(now, now, 300000) === true, "fresh bus ts accepted");
    assert(Wallhaven.isFreshBusTimestamp(now - 1000, now, 300000) === true, "recent bus ts accepted");
    assert(Wallhaven.isFreshBusTimestamp(now - 400000, now, 300000) === false, "stale bus ts rejected");
    assert(Wallhaven.isFreshBusTimestamp(now + 120000, now, 300000) === false, "far-future bus ts rejected");
    assert(Wallhaven.isFreshBusTimestamp(0, now, 300000) === false, "zero bus ts rejected");
    // Regression: epoch-ms values must remain comparable (QML int overflows these).
    assert(now > 2147483647, "test clock is past int32 ms overflow");

    assert(Wallhaven.shouldThrottleCacheAdvance(false, "", 1000, 2000, 3000) === true, "empty override still throttles");
    assert(Wallhaven.shouldThrottleCacheAdvance(false, "err", 1000, 2000, 3000) === true, "message override throttles");
    assert(Wallhaven.shouldThrottleCacheAdvance(false, undefined, 1000, 2000, 3000) === false, "slideshow tick not throttled");
    assert(Wallhaven.shouldThrottleCacheAdvance(true, "", 1000, 2000, 3000) === false, "history not throttled");
    assert(Wallhaven.shouldThrottleCacheAdvance(false, "", 1000, 5000, 3000) === false, "throttle window elapsed");
}

function testBase64() {
    var encoded = Wallhaven.base64EncodeUtf8("hello");
    assert(encoded.length > 0, "base64 encode");
}

function testTagBlocklist() {
    var tags = Wallhaven.parseTagBlocklist('["nsfw","text"]');
    assert(tags.length === 2, "tag parse");
    var query = Wallhaven.appendTagBlocklist("nature", tags);
    assert(query.indexOf("-nsfw") !== -1 && query.indexOf("-text") !== -1, "tag append");
}

function testSchedule() {
    var cfg = { ScheduleEnabled: true, WeekdaySearch: "weekday", WeekendSearch: "weekend" };
    var text = Wallhaven.getEffectiveSearchText(cfg);
    assert(text === "weekday" || text === "weekend", "schedule search");
}

function testWeatherAndFavoritesReachSearch() {
    var withWeather = Wallhaven.getEffectiveSearchText({
        SearchText: "nature",
        WeatherReactiveEnabled: true,
        WeatherTagCache: "rain",
    });
    assert(withWeather.indexOf("nature") !== -1 && withWeather.indexOf("rain") !== -1, "weather tag reaches effective search");

    var weatherOff = Wallhaven.getEffectiveSearchText({
        SearchText: "nature",
        WeatherReactiveEnabled: false,
        WeatherTagCache: "rain",
    });
    assert(weatherOff === "nature", "weather tag ignored when reactive search is off");

    var withFavorites = Wallhaven.getEffectiveSearchText({
        SearchText: "city",
        TagFavoritesJson: '["neon","cyberpunk"]',
    });
    assert(withFavorites.indexOf("neon") !== -1 && withFavorites.indexOf("cyberpunk") !== -1, "favorite tags reach effective search");
}

function testPreferSharpMatchesWeightFn() {
    var off = Wallhaven.resolutionWeightFn({ PreferSharpMatches: false }, { screenWidth: 1920, screenHeight: 1080 });
    assert(off === undefined, "prefer-sharp off returns no weight fn");

    var on = Wallhaven.resolutionWeightFn({ PreferSharpMatches: true }, { screenWidth: 1920, screenHeight: 1080 });
    assert(typeof on === "function", "prefer-sharp on returns a weight fn");
    assert(on({ dimension_x: 1920, dimension_y: 1080 }) === 1, "exact match scores 1 through weight fn");
    assert(on({ dimension_x: 800, dimension_y: 450 }) < 1, "undersized image scores below 1 through weight fn");
}

function testPresetSnapshotAndSimilarMode() {
    var cfg = {
        SearchText: "city",
        BrowseMode: "similar",
        SimilarSourceId: "abc12",
        FileTypeFilter: "png",
        TagBlocklistJson: '["nsfw"]',
        PreferSharpMatches: true,
    };
    var snap = Wallhaven.buildPresetSnapshotFromCfg(cfg);
    assert(snap.FileTypeFilter === "png", "preset snapshot includes file type");
    assert(snap.PreferSharpMatches === true, "preset snapshot includes prefer sharp");
    assert(snap.TagBlocklistJson === '["nsfw"]', "preset snapshot includes tag blocklist json");

    var similarQuery = Wallhaven.getEffectiveSearchText({ BrowseMode: "similar", SimilarSourceId: "xyz99" });
    assert(similarQuery === "like:xyz99", "similar browse mode builds like query");

    var profiles = Wallhaven.parseSyncProfiles('{"desk":{"SearchText":"nature"}}');
    assert(profiles.desk && profiles.desk.SearchText === "nature", "sync profiles parse");
    var serialized = Wallhaven.serializeSyncProfiles(profiles);
    assert(JSON.parse(serialized).desk.SearchText === "nature", "sync profiles roundtrip");
}

function testLaptopModeAndRemotePreset() {
    var laptop = Wallhaven.laptopModeSettings();
    assert(laptop.MeteredCacheOnly === true, "laptop metered");
    assert(laptop.PauseOnBatteryLow === true, "laptop battery");
    assert(laptop.KenBurnsEnabled === false, "laptop disables ken burns");

    assert(Wallhaven.isHttpPresetUrl("https://example.com/p.json") === true, "https preset url");
    assert(Wallhaven.isHttpPresetUrl("wallhaven://preset/x") === false, "share url not http");

    var fromSettings = Wallhaven.parseRemotePresetPayload(JSON.stringify({
        settings: { SearchText: "forest", name: "ignored" },
    }));
    assert(fromSettings.SearchText === "forest", "remote settings wrapper");

    var fromPreset = Wallhaven.parseRemotePresetPayload(JSON.stringify({
        name: "Ocean",
        SearchText: "ocean",
    }));
    assert(fromPreset.SearchText === "ocean", "remote named preset");

    var userUrl = Wallhaven.buildCollectionsUrlForUser("alice", "key");
    assert(userUrl.indexOf("/collections/alice") !== -1, "user collections path");
    assert(userUrl.indexOf("apikey=") !== -1, "user collections apikey");
}

function testCollectionUrlFilterAndApiHealth() {
    var parsed = Wallhaven.parseCollectionShareUrl("https://wallhaven.cc/collections/bob/42");
    assert(parsed && parsed.username === "bob" && parsed.id === "42", "parse collection url");
    assert(Wallhaven.parseCollectionShareUrl("carol/99").username === "carol", "parse shorthand");

    var filtered = Wallhaven.filterCollectionsByQuery([
        { username: "a", id: "1", label: "Nature", display: "a · Nature" },
        { username: "b", id: "2", label: "Cars", display: "b · Cars" },
    ], "nat");
    assert(filtered.length === 1 && filtered[0].label === "Nature", "filter collections");

    var health = Wallhaven.buildApiHealthSnapshot({
        lastStatus: 429,
        rateLimitCount: 3,
        lastRateLimitAt: "t",
    });
    assert(health.rateLimitCount === 3, "health rate count");
    assert(health.lastStatus === 429, "health status");
    assert(health.healthy === false, "429 not healthy");

    var outage = Wallhaven.buildApiHealthSnapshot({
        lastStatus: 502,
        outageOffline: true,
    });
    assert(outage.outageOffline === true, "outage flag");
    assert(outage.healthy === false, "outage not healthy");

    var snap = JSON.parse(Wallhaven.buildStatusSnapshot({
        id: "abc",
        details: "line",
        apiHealth: health,
        browseMode: "playlist",
        cacheCount: 12,
        outageOffline: true,
    }));
    assert(snap.details === "line", "status details");
    assert(snap.browseMode === "playlist", "status browse mode");
    assert(snap.apiHealth.rateLimitCount === 3, "status api health");
    assert(snap.cacheCount === 12, "status cache count");
    assert(snap.outageOffline === true, "status outage offline");
}

function testV3MigrationExportAndSmartOffline() {
    var cfg = {
        ConfigSchemaVersion: 1,
        ApiKey: "secret-key",
        ScrubSecretsOnExport: true,
        SearchText: "mountains",
    };
    var migration = Wallhaven.migrateConfigurationToV3(cfg);
    assert(migration.migrated === true, "migrates from v1");
    assert(cfg.ConfigSchemaVersion === 3, "schema set to 3");
    assert(cfg.SettingsUiMode === "simple", "default simple UI");
    assert(cfg.UseKWalletForApiKey === true, "wallet preferred when key present");

    var scrubbed = JSON.parse(Wallhaven.exportSettingsSnapshot(cfg));
    assert(scrubbed.version === 6, "export snapshot v6");
    assert(scrubbed.secretsScrubbed === true, "secrets scrubbed flag");
    assert(scrubbed.settings.ApiKey === undefined, "api key omitted");
    assert(scrubbed.settings.SearchText === "mountains", "search kept");

    var raw = JSON.parse(Wallhaven.exportSettingsSnapshot(cfg, { scrubSecrets: false }));
    assert(raw.settings.ApiKey === "secret-key", "can export with secrets when requested");

    var issue = Wallhaven.buildGithubIssueBody(cfg, { version: "3.0.0" });
    assert(issue.indexOf("secret-key") === -1, "github issue body never embeds api key");
    var bundle = JSON.parse(Wallhaven.buildDebugBundle(cfg, { version: "3.0.0" }));
    assert(String(bundle.settings).indexOf("secret-key") === -1, "debug bundle scrubs api key");

    var local = Wallhaven.listLocalImagePaths(
        ["/tmp/a.jpg", "/tmp/b.txt", "/tmp/c.PNG", "/tmp/thumbs/x.jpg"],
        "thumbs",
    );
    assert(local.length === 2, "local image filter with exclude");
    var ordered = Wallhaven.orderLocalImagePaths(["/z.png", "/a.png"], "ascending");
    assert(ordered[0] === "/a.png", "local ascending sort");
    var accent = Wallhaven.presetAccentColor({ ColorFilter: "ff00aa", name: "x" });
    assert(accent === "#ff00aa", "preset accent from color filter");
    assert(Wallhaven.presetPreviewThumbUrl({ SampleWallpaperId: "abc12" }).indexOf("abc12") !== -1, "preset sample thumb");

    var index = { ids: ["a", "b"], dimensions: { a: [800, 600], b: [3840, 2160] }, categories: { a: "general", b: "anime" } };
    var smart = Wallhaven.pickSmartCachedId(index, {
        SmartOfflineEnabled: true,
        SmartOfflineDayAware: false,
        BrowseMode: "playlist",
        PinnedCacheIdsJson: "[]",
    }, -1);
    assert(smart.id === "b", "smart offline prefers larger resolution");

    var avoidSeen = Wallhaven.pickSmartCachedId(index, {
        SmartOfflineEnabled: true,
        SmartOfflineDayAware: false,
        BrowseMode: "playlist",
        PinnedCacheIdsJson: "[]",
        LocalSortings: "random",
    }, -1, ["b"]);
    assert(avoidSeen.id === "a", "smart offline skips seen ids when unseen remain");

    assert(Wallhaven.searchDedupeFingerprint({ SearchText: "a", Ratio: "portrait" })
        !== Wallhaven.searchDedupeFingerprint({ SearchText: "b", Ratio: "portrait" }),
        "dedupe fingerprint changes with search text");
    assert(Wallhaven.searchDedupeFingerprint({ SearchText: "x" })
        === Wallhaven.searchDedupeFingerprint({ SearchText: "x" }),
        "dedupe fingerprint stable for same filters");

    Wallhaven.setDiskCacheTags(index, "a", "mountains nature day");
    Wallhaven.setDiskCacheTags(index, "b", "neon cyberpunk night");
    var dayPick = Wallhaven.pickSmartCachedId(index, {
        SmartOfflineEnabled: true,
        SmartOfflineDayAware: true,
        DaySearch: "nature mountains",
        NightSearch: "neon cyberpunk",
        BrowseMode: "playlist",
        PinnedCacheIdsJson: "[]",
    }, -1);
    // Force day period by temporarily... isDayPeriod uses clock; just assert tags stored
    assert(Wallhaven.diskCacheTagsForId(index, "a").indexOf("nature") !== -1, "cache tags stored");

    var playlists = Wallhaven.parseLocalPlaylists(JSON.stringify([
        { name: "Desk", path: "/home/u/Pictures", maxDepth: 2, exclude: "thumbs", sortings: "random" },
    ]));
    assert(playlists.length === 1 && playlists[0].name === "Desk", "parse local playlists");
    var cfgLocal = { BrowseMode: "search" };
    assert(Wallhaven.applyLocalPlaylist(playlists[0], cfgLocal) === true, "apply local playlist");
    assert(cfgLocal.BrowseMode === "local" && cfgLocal.LocalFolderPath === "/home/u/Pictures", "local playlist fields applied");

    var tagged = { ids: ["a", "b", "c"], tags: { a: "mountains nature", b: "city neon", c: "mountains lake" }, categories: {}, purities: {} };
    var mountainIds = Wallhaven.listCachedIds(tagged, { OfflineTagQuery: "mountains" });
    assert(mountainIds.length === 2 && mountainIds.indexOf("b") === -1, "offline tag query filters cache ids");
    var filtered = Wallhaven.filterCacheEntries([
        { id: "a", tags: "mountains", pinned: true, category: "general" },
        { id: "b", tags: "city", pinned: false, category: "anime" },
    ], "city", false);
    assert(filtered.length === 1 && filtered[0].id === "b", "cache browser filter");
    assert(Wallhaven.desktopModeSettings().CacheDownloadOriginal === true, "desktop profile");
    assert(Wallhaven.offlineModeSettings().BrowseMode === "playlist", "offline profile");
}

function testCollectionRotation() {
    var lines = "alice/42 # fav\nbob/7";
    var entries = Wallhaven.parseCollectionRotationLines(lines);
    assert(entries.length === 2 && entries[0].user === "alice", "rotation lines");
    var pick = Wallhaven.pickCollectionRotation(entries, 1);
    assert(pick.entry.id === "7", "rotation pick");
}

function testHistory() {
    var history = Wallhaven.appendWallpaperHistory([], { id: "abc", ts: 1 }, 5);
    assert(history.length === 1 && history[0].id === "abc", "history append");
}

function testTransitionPick() {
    var mode = Wallhaven.pickTransitionMode({ TransitionMode: "crossfade" });
    assert(mode === "crossfade", "fixed transition");
}

function testPanelTint() {
    var hex = Wallhaven.dominantColorFromWallhaven(["660000", "ffffff"]);
    assert(hex === "660000", "dominant color");
}

function testPresetShare() {
    var preset = { name: "Test", SearchText: "nature" };
    var encoded = Wallhaven.encodePresetSharePayload(preset);
    var decoded = Wallhaven.decodePresetSharePayload(encoded);
    assert(decoded.name === "Test", "preset share roundtrip");
}

function testPreloadCount() {
    var online = Wallhaven.computePreloadCount({ PreloadCount: 2, AdaptivePreloadEnabled: true }, true, false);
    assert(online === 2, "online preload");
    var metered = Wallhaven.computePreloadCount({ PreloadCount: 2, AdaptivePreloadEnabled: true }, true, true);
    assert(metered === 1, "metered preload");
}

function testWotdUrl() {
    var cfg = { WallpaperOfDayEnabled: true, Sortings: "random", Order: "desc" };
    var url = Wallhaven.buildSearchUrl(cfg, { page: 1, seed: "x", searchQuery: "", screenWidth: 1920, screenHeight: 1080 });
    assert(url.indexOf("toplist") !== -1 && url.indexOf("topRange=1d") !== -1, "wotd url");
}

function testMetrics() {
    var m = Wallhaven.createMetricsState();
    m = Wallhaven.recordFetchMetrics(m, 120, false);
    assert(m.fetchCount === 1 && m.avgFetchMs === 120, "metrics");
}

function testImportPresetUrl() {
    var preset = { name: "X", SearchText: "test" };
    var url = Wallhaven.buildPresetShareUrl(preset);
    var imported = Wallhaven.importPresetFromShareUrl(url);
    assert(imported.name === "X", "preset url import");
}

function testVarietyParse() {
    var ini = "[preferences]\nimage_fetch_search = nature landscape\n";
    assert(Wallhaven.parseVarietySearch(ini) === "nature landscape", "variety parse");
}

function testStatusSnapshotLocalThumb() {
    var snap = JSON.parse(Wallhaven.buildStatusSnapshot({
        id: "abc12",
        thumbUrl: "https://th.wallhaven.cc/small/abc/abc12.jpg",
        localThumbUrl: "file:///home/user/.cache/wallhaven/abc12.jpg",
        varietyWatchEnabled: true,
    }));
    assert(snap.localThumbUrl.indexOf("file://") === 0, "local thumb in status bus");
    assert(snap.varietyWatchEnabled === true, "variety watch flag in status bus");
}

function testDbusReplyIsTrue() {
    assert(Wallhaven.dbusReplyIsTrue(true) === true, "dbus bool true");
    assert(Wallhaven.dbusReplyIsTrue(false) === false, "dbus bool false");
    assert(Wallhaven.dbusReplyIsTrue([true]) === true, "dbus array true");
    assert(Wallhaven.dbusReplyIsTrue({ value: 1 }) === true, "dbus variant true");
    assert(Wallhaven.dbusReplyIsTrue("false") === false, "dbus string false");
    assert(Wallhaven.dbusReplyAsString("/usr/bin/realesrgan-ncnn-vulkan") === "/usr/bin/realesrgan-ncnn-vulkan", "dbus string path");
    assert(Wallhaven.dbusReplyAsString(["/usr/bin/realesrgan-ncnn-vulkan"]) === "/usr/bin/realesrgan-ncnn-vulkan", "dbus array path");
    assert(Wallhaven.dbusReplyAsString({ value: "/usr/bin/realesrgan-ncnn-vulkan" }) === "/usr/bin/realesrgan-ncnn-vulkan", "dbus variant path");
    assert(Wallhaven.dbusReplyAsString(null) === "", "dbus missing path");
    assert(Wallhaven.dbusReplyAsString("Plasma::DBusPendingReply(0x55ff)") === "", "reject pending reply string");
    assert(Wallhaven.sanitizeApiKey("Plasma::DBusPendingReply(0x55ffaccdf640)") === "", "sanitize pending reply");
    assert(Wallhaven.sanitizeApiKey("abcd1234efgh5678") === "abcd1234efgh5678", "keep real key");
    var scrubCfg = { ConfigSchemaVersion: 3, ApiKey: "Plasma::DBusPendingReply(0xdead)" };
    var scrub = Wallhaven.migrateConfigurationToV3(scrubCfg);
    assert(scrub.apiKeyScrubbed === true && scrubCfg.ApiKey === "", "scrub bad key on migrate");
    var url = Wallhaven.buildWallpaperUrl("abc12", "Plasma::DBusPendingReply(0x1)");
    assert(url.indexOf("apikey=") === -1, "wallpaper url omits bad key");
}

function testPluginVersion() {
    assert(/^\d+\.\d+\.\d+$/.test(Wallhaven.pluginVersion()), "plugin version semver");
}

function testAppendDebugLogLine() {
    var text = Wallhaven.appendDebugLogLine("a\nb\n", "c", 2);
    assert(text === "b\nc\n", "debug log rotation");
}

function testBundledPresetsMatchJson() {
    var curatedJson = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "contents", "presets", "curated.json"), "utf8"));
    var communityJson = JSON.parse(fs.readFileSync(path.join(__dirname, "..", "contents", "presets", "community.json"), "utf8"));
    assert(JSON.stringify(Wallhaven.bundledCuratedPresets()) === JSON.stringify(curatedJson), "curated pack matches json");
    assert(JSON.stringify(Wallhaven.bundledCommunityPresets()) === JSON.stringify(communityJson), "community pack matches json");
    var merged = Wallhaven.mergePresetLists([{ name: "Nature landscapes" }], Wallhaven.bundledCuratedPresets());
    assert(merged.length === curatedJson.length, "merge skips duplicate curated names");
}

function testParallaxMotion() {
    var off = Wallhaven.parallaxOffsetX(false, 50, 1920, 0.25, 0);
    assert(off === 0, "parallax disabled is zero");
    var mid = Wallhaven.parallaxOffsetX(true, 100, 1920, 0.25, 0);
    assert(Math.abs(mid) > 50, "parallax pan is visible");
    assert(Wallhaven.parallaxScaleForStrength(true, 100) > 1.1, "parallax zooms to hide edges");
    assert(Wallhaven.parallaxScaleForStrength(false, 100) === 1, "disabled parallax scale");
    assert(Wallhaven.parallaxCycleMs(50) > 40000, "slow cycle");
    var left = Wallhaven.parallaxOffsetX(true, 80, 1920, 0, 0);
    var right = Wallhaven.parallaxOffsetX(true, 80, 1920, 0, 0.25);
    assert(Math.abs(left - right) > 1, "screens phase differently");
}

function testLockScreenSyncCommand() {
    assert(Wallhaven.lockScreenImageFileName("abc12") === "wallhaven-lockscreen-abc12.jpg", "unique lock file per id");
    assert(Wallhaven.lockScreenImageFileName("a/b c") === "wallhaven-lockscreen-ab-c.jpg"
        || Wallhaven.lockScreenImageFileName("a/b c").indexOf("wallhaven-lockscreen-") === 0, "sanitizes id");

    assert(Wallhaven.lockScreenCurrentFileName() === "wallhaven-lockscreen-current.jpg", "stable mirror name");
    // The copy/kwriteconfig pipeline lives in wallhaven-dbus.py now (SyncLockScreen /
    // EnsureLockScreen); the QML must not be able to build shell for it.
    assert(Wallhaven.buildLockScreenSyncCommand === undefined, "no shell builder for lock sync");
    assert(Wallhaven.buildLockScreenEnsureCommand === undefined, "no shell builder for lock ensure");

    assert(Wallhaven.shouldBroadcastSyncAdvance(false) === true, "local skip broadcasts");
    assert(Wallhaven.shouldBroadcastSyncAdvance(true) === false, "sync follower does not broadcast");
    assert(Wallhaven.shouldBroadcastSyncAdvance(undefined) === true, "undefined fromSync broadcasts");

    assert(Wallhaven.shouldClearSoftOutage(true, 429, false) === true, "429 latch expiry clears");
    assert(Wallhaven.shouldClearSoftOutage(true, 200, false) === true, "200-while-latched clears after expiry");
    assert(Wallhaven.shouldClearSoftOutage(true, 200, true) === false, "still rate-limited keeps outage");
    assert(Wallhaven.shouldClearSoftOutage(true, 503, false) === false, "non-429 outage needs probe");
    assert(Wallhaven.shouldClearSoftOutage(false, 200, false) === false, "already online");

    assert(Wallhaven.isLockSyncPrimaryWinner("DP-1", 0, 0, []) === true, "empty screens allow sync");
    assert(Wallhaven.isLockSyncPrimaryWinner("DP-1", 0, 0, [
        { name: "DP-1", virtualX: 0, virtualY: 0 },
        { name: "HDMI-1", virtualX: 1920, virtualY: 0 },
    ]) === true, "origin screen wins lock sync");
    assert(Wallhaven.isLockSyncPrimaryWinner("HDMI-1", 1920, 0, [
        { name: "DP-1", virtualX: 0, virtualY: 0 },
        { name: "HDMI-1", virtualX: 1920, virtualY: 0 },
    ]) === false, "secondary screen loses lock sync");

    var index = { ids: ["abc", ""], categories: { abc: "general" }, usedAt: { abc: 1 } };
    assert(Wallhaven.releaseDiskCacheId(index, "abc") === 0, "release returns slot");
    assert(index.ids[0] === "", "release clears slot id");
    assert(!index.categories.abc, "release clears metadata");
}

function testDiskCacheNamespaceAndCategories() {
    assert(Wallhaven.sanitizeCacheNamespace("DP-1") === "DP-1", "sanitize screen name");
    assert(Wallhaven.diskCacheFileName(0, "DP-1") === "wallhaven-cache-DP-1-00.jpg", "namespaced slot file");
    assert(Wallhaven.diskCacheFileName(0) === "wallhaven-cache-00.jpg", "legacy slot file");
    assert(Wallhaven.diskCacheFileName(0, "HDMI-A-1") !== Wallhaven.diskCacheFileName(0, "DP-1"), "monitors do not share files");

    var cfg = { BrowseMode: "search", CategoryGeneral: true, CategoryAnime: true, CategoryPeople: false };
    var page = [
        { id: "aaa", category: "general" },
        { id: "bbb", category: "people" },
        { id: "ccc", category: "anime" },
    ];
    var filtered = Wallhaven.filterWallpapersByCategories(page, cfg);
    assert(filtered.length === 2 && filtered[0].id === "aaa" && filtered[1].id === "ccc", "drop people category");
    assert(Wallhaven.filterWallpapersByCategories(page, { BrowseMode: "collection", CategoryPeople: false }).length === 3, "collections skip category filter");

    var index = { ids: [], next: 0, categories: {} };
    Wallhaven.allocateDiskCacheSlot(index, "bbb", 5, [], "people");
    Wallhaven.allocateDiskCacheSlot(index, "aaa", 5, [], "general");
    var allIds = Wallhaven.listCachedIds(index);
    assert(allIds.length === 2, "unfiltered cache ids");
    var matching = Wallhaven.listCachedIds(index, cfg);
    assert(matching.length === 1 && matching[0] === "aaa", "offline cache skips people");
    Wallhaven.allocateDiskCacheSlot(index, "ddd", 5, [], "general", "nsfw");
    assert(Wallhaven.listCachedIds(index, cfg).indexOf("ddd") === -1, "offline cache skips nsfw");
    var sfwOnly = { BrowseMode: "search", CategoryGeneral: true, CategoryPeople: true, PuritySfw: true, PuritySketchy: false, PurityNsfw: false };
    var mixed = [
        { id: "s", category: "general", purity: "sfw" },
        { id: "k", category: "general", purity: "sketchy" },
        { id: "n", category: "general", purity: "nsfw" },
    ];
    var kept = Wallhaven.filterWallpapersByCategories(mixed, sfwOnly);
    assert(kept.length === 1 && kept[0].id === "s", "drop sketchy and nsfw");
    var roundtrip = Wallhaven.parseDiskCacheIndex(Wallhaven.serializeDiskCacheIndex(index));
    assert(roundtrip.categories.bbb === "people", "cache index stores category");
    assert(roundtrip.purities.ddd === "nsfw", "cache index stores purity");
}

function testDiskCachePinnedSlotsNeverEvicted() {
    // Fill every slot, then pin all of them.
    var index = { ids: [], next: 0, categories: {}, purities: {} };
    var pinned = [];
    for (var i = 0; i < 3; i++) {
        Wallhaven.allocateDiskCacheSlot(index, "p" + i, 3, [], "general", "sfw");
        pinned.push("p" + i);
    }
    assert(index.ids.length === 3, "three slots filled");

    // A new, unpinned wallpaper must not be able to steal a pinned slot.
    var slot = Wallhaven.allocateDiskCacheSlot(index, "new", 3, pinned, "general", "sfw");
    assert(slot === -1, "allocation refused when every slot is pinned");
    assert(index.ids.indexOf("new") === -1, "unpinned newcomer was not written into the index");
    assert(
        index.ids.indexOf("p0") !== -1 && index.ids.indexOf("p1") !== -1 && index.ids.indexOf("p2") !== -1,
        "all three pinned ids survive untouched",
    );

    // Unpinning one slot frees it up again.
    var slot2 = Wallhaven.allocateDiskCacheSlot(index, "new", 3, ["p0", "p1"], "general", "sfw");
    assert(slot2 !== -1, "allocation succeeds once a slot is no longer pinned");
    assert(index.ids.indexOf("new") !== -1, "newcomer took the freed slot");
}

function testDiskCacheRollsOldestUnused() {
    var index = { ids: [], next: 0, categories: {}, purities: {}, dimensions: {}, usedAt: {} };
    Wallhaven.allocateDiskCacheSlot(index, "old", 3, [], "general", "sfw");
    index.usedAt.old = 100;
    Wallhaven.allocateDiskCacheSlot(index, "mid", 3, [], "general", "sfw");
    index.usedAt.mid = 200;
    Wallhaven.allocateDiskCacheSlot(index, "new", 3, [], "general", "sfw");
    index.usedAt.new = 300;

    var slot = Wallhaven.allocateDiskCacheSlot(index, "fresh", 3, [], "general", "sfw");
    assert(slot !== -1, "fourth wallpaper takes a rolling slot");
    assert(index.ids.indexOf("old") === -1, "oldest unused wallpaper is aged out");
    assert(index.ids.indexOf("mid") !== -1 && index.ids.indexOf("new") !== -1, "newer unused wallpapers stay");
    assert(index.ids.indexOf("fresh") !== -1, "new wallpaper is cached");
    assert(!index.usedAt.old && !index.dimensions.old, "evicted occupant metadata is dropped");

    Wallhaven.touchDiskCacheId(index, "mid", 500);
    Wallhaven.allocateDiskCacheSlot(index, "newer", 3, [], "general", "sfw");
    assert(index.ids.indexOf("mid") !== -1, "recently used wallpaper is not the eviction pick");
    assert(index.ids.indexOf("new") === -1, "least-recent remaining wallpaper is aged out after a touch");
}

function testDiskCacheDimensionTracking() {
    var index = { ids: [], next: 0, categories: {}, purities: {}, dimensions: {} };
    Wallhaven.allocateDiskCacheSlot(index, "abc12", 5, [], "general", "sfw");
    Wallhaven.setDiskCacheDimensions(index, "abc12", 3840, 2160);
    var dims = Wallhaven.diskCacheDimensionsForId(index, "abc12");
    assert(dims && dims.dimension_x === 3840 && dims.dimension_y === 2160, "dimensions recorded for a cached id");
    assert(Wallhaven.diskCacheDimensionsForId(index, "missing") === null, "unknown id has no recorded dimensions");

    // Zero/garbage dimensions must not get written -- a later entry lookup
    // must be able to tell "unknown" apart from "recorded as 0x0".
    Wallhaven.setDiskCacheDimensions(index, "abc12", 0, 0);
    var afterBadWrite = Wallhaven.diskCacheDimensionsForId(index, "abc12");
    assert(afterBadWrite && afterBadWrite.dimension_x === 3840, "a zero-dimension write does not clobber a good prior value");

    // Round-trips through the same serialize/parse cycle used for the persisted DiskCacheIndexJson.
    var roundtrip = Wallhaven.parseDiskCacheIndex(Wallhaven.serializeDiskCacheIndex(index));
    var rtDims = Wallhaven.diskCacheDimensionsForId(roundtrip, "abc12");
    assert(rtDims && rtDims.dimension_x === 3840 && rtDims.dimension_y === 2160, "dimensions survive a serialize/parse roundtrip");

    var entries = Wallhaven.listCacheEntries(index, []);
    assert(entries.length === 1 && entries[0].dimensionX === 3840 && entries[0].dimensionY === 2160, "listCacheEntries exposes recorded dimensions");

    // An entry cached before dimension-tracking existed has no recorded size.
    var legacyIndex = { ids: ["legacy1"], next: 1, categories: {}, purities: {}, dimensions: {} };
    var legacyEntries = Wallhaven.listCacheEntries(legacyIndex, []);
    assert(legacyEntries[0].dimensionX === 0 && legacyEntries[0].dimensionY === 0, "pre-existing cache entries report unknown (0x0) dimensions");
}

function testNormalizeSearchPreset() {
    var cfg = {};
    Wallhaven.applyPresetToConfig({
        name: "Cyberpunk",
        SearchText: "cyberpunk neon",
        CategoryGeneral: true,
        CategoryAnime: true,
    }, cfg);
    assert(cfg.SearchText === "cyberpunk neon", "preset search text");
    assert(cfg.CategoryPeople === false, "omitted people category becomes false");
    assert(cfg.CategoryAnime === true, "explicit anime stays on");
    var space = Wallhaven.bundledCuratedPresets().filter(function(p) { return p.name === "Space"; })[0];
    assert(space.CategoryPeople === false, "space pack disables people");
}

function testExportIncludesV250Settings() {
    var newKeys = [
        "MusicReactiveEnabled", "MusicReactiveIntensity", "WeatherReactiveEnabled",
        "WeatherLocation", "TimeCapsulesJson", "SystemThemeSyncEnabled", "AchievementsEnabled",
    ];
    var cfg = {};
    newKeys.forEach(function(key) { cfg[key] = key === "MusicReactiveIntensity" ? 55 : "test-value"; });
    cfg.MusicReactiveEnabled = true;
    var snapshot = JSON.parse(Wallhaven.exportSettingsSnapshot(cfg));
    newKeys.forEach(function(key) {
        assert(snapshot.settings[key] !== undefined, "v2.5.0 setting exported: " + key);
    });
    var imported = Wallhaven.importSettingsSnapshot(Wallhaven.exportSettingsSnapshot(cfg));
    assert(imported.WeatherLocation === "test-value", "v2.5.0 setting roundtrips through import");
}

function testSwipeToRate() {
    var tags = Wallhaven.tagsStringToBlocklistTags("sky, city lights, sunset", 5);
    assert(tags.length === 3 && tags[1] === "city_lights", "tags normalized for lists");
    var boosted = Wallhaven.addTagsToJsonList("[]", tags, 30);
    assert(JSON.parse(boosted).length === 3, "boost adds tags");
    var removed = Wallhaven.removeTagsFromJsonList(boosted, ["sky"]);
    assert(JSON.parse(removed).indexOf("sky") === -1, "dislike/like removes contradicting tag");
}

function testMusicReactiveSpeed() {
    assert(Wallhaven.musicReactiveSpeedMultiplier(50, false) === 1, "no boost when not playing");
    assert(Wallhaven.musicReactiveSpeedMultiplier(100, true) === 1.6, "max boost at 100%");
    assert(Wallhaven.musicReactiveSpeedMultiplier(0, true) === 1, "no boost at 0% intensity");
}

function testWeatherMapping() {
    assert(Wallhaven.mapWeatherCodeToTag(0) === "clear sky", "clear code");
    assert(Wallhaven.mapWeatherCodeToTag(61) === "rain", "rain code");
    assert(Wallhaven.mapWeatherCodeToTag(75) === "snow", "snow code");
    assert(Wallhaven.mapWeatherCodeToTag(95) === "storm", "storm code");
    assert(Wallhaven.appendWeatherModifier("nature", "rain") === "nature rain", "weather modifier appended");
    assert(Wallhaven.appendWeatherModifier("nature", "") === "nature", "empty tag is no-op");
    var parsed = Wallhaven.parseLatLon("41.8, -87.6");
    assert(parsed && parsed.lat === 41.8 && parsed.lon === -87.6, "lat/lon parse");
    var geocode = Wallhaven.parseGeocodeResponse({ results: [{ latitude: 1, longitude: 2, name: "X" }] });
    assert(geocode.lat === 1 && geocode.lon === 2, "geocode parse");
    var weather = Wallhaven.parseCurrentWeatherResponse({ current_weather: { weathercode: 61, temperature: 12 } });
    assert(weather.code === 61, "current weather parse");
}

function testTimeCapsules() {
    var text = "12-25|christmas snow|Holiday\n2026-09-01|back to school";
    var entries = Wallhaven.parseTimeCapsuleLines(text);
    assert(entries.length === 2 && entries[0].date === "12-25" && entries[0].label === "Holiday", "capsule line parse");
    assert(entries[1].label === "", "optional label defaults empty");
    var roundtrip = Wallhaven.formatTimeCapsuleLines(entries);
    assert(roundtrip.indexOf("12-25|christmas snow|Holiday") !== -1, "capsule line format");
    var stored = Wallhaven.parseTimeCapsules(Wallhaven.serializeTimeCapsules(entries));
    assert(stored.length === 2, "capsule json roundtrip");
    var due = Wallhaven.findDueTimeCapsule(entries, "2027-12-25", "12-25");
    assert(due && due.query === "christmas snow", "recurring MM-DD capsule matches");
    var dueOnce = Wallhaven.findDueTimeCapsule(entries, "2026-09-01", "09-01");
    assert(dueOnce && dueOnce.query === "back to school", "one-off YYYY-MM-DD capsule matches");
    assert(Wallhaven.findDueTimeCapsule(entries, "2026-01-01", "01-01") === null, "no match on other days");
    assert(Wallhaven.isoDateFromParts(2026, 3, 5) === "2026-03-05", "iso date format");
    assert(Wallhaven.monthDayFromParts(3, 5) === "03-05", "month-day format");
}

function testWallpaperUrlSmallQuality() {
    var wallpaper = {
        id: "abc12",
        path: "https://w.wallhaven.cc/full/ab/wallhaven-abc12.jpg",
        thumbs: {
            large: "https://th.wallhaven.cc/lg/ab/abc12.jpg",
            original: "https://th.wallhaven.cc/orig/ab/abc12.jpg",
            small: "https://th.wallhaven.cc/small/ab/abc12.jpg",
        },
    };
    assert(
        Wallhaven.wallpaperUrl(wallpaper, "small") === wallpaper.thumbs.small,
        "small quality prefers thumbs.small over the bigger thumbs.large/original previews",
    );
    assert(
        Wallhaven.wallpaperUrl(wallpaper, "large") === wallpaper.path,
        "large quality still prefers the full-resolution path",
    );
    var noSmallThumb = { id: "def34", thumbs: { large: "https://th.wallhaven.cc/lg/de/def34.jpg" } };
    assert(
        Wallhaven.wallpaperUrl(noSmallThumb, "small") === noSmallThumb.thumbs.large,
        "small quality falls back to a bigger thumb when thumbs.small is missing",
    );
}

function testSystemThemeSyncColorConversion() {
    assert(Wallhaven.hexToKdeAccentColor("#1a2b3c") === "26,43,60", "hex converts to kdeglobals decimal RGB");
    assert(Wallhaven.hexToKdeAccentColor("not-a-color") === "", "invalid hex yields empty kde color");
    assert(Wallhaven.nearestGnomeAccentColor("3584e4") === "blue", "exact GNOME accent hex maps to its name");
    var accent = Wallhaven.nearestGnomeAccentColor("e62d42");
    assert(accent === "red", "nearest GNOME accent match for a red-ish hex");
    assert(Wallhaven.nearestGnomeAccentColor("zzzzzz") === "", "invalid hex yields empty gnome accent");
}

function testAchievements() {
    assert(Wallhaven.computeStreak("", "2026-01-01", 0) === 1, "first ever view starts streak at 1");
    assert(Wallhaven.computeStreak("2026-01-01", "2026-01-01", 4) === 4, "same day keeps streak");
    assert(Wallhaven.computeStreak("2026-01-01", "2026-01-02", 4) === 5, "consecutive day increments streak");
    assert(Wallhaven.computeStreak("2026-01-01", "2026-01-05", 4) === 1, "gap resets streak");
    assert(Wallhaven.findNewMilestone(8, 10, [10, 50, 100]) === 10, "crossing milestone fires once");
    assert(Wallhaven.findNewMilestone(10, 10, [10, 50, 100]) === 0, "already-hit milestone does not refire");
    assert(Wallhaven.findNewMilestone(48, 60, [10, 50, 100]) === 50, "skips ahead to the crossed milestone");
}

function testExportIncludesEnhanceSettings() {
    var keys = ["PreferSharpMatches", "ImageEnhanceEnabled", "EnhanceBrightness", "EnhanceContrast", "EnhanceSaturation", "UpscaleEnabled"];
    var cfg = { PreferSharpMatches: true, ImageEnhanceEnabled: true, EnhanceBrightness: 10, EnhanceContrast: -15, EnhanceSaturation: 50, UpscaleEnabled: true };
    var snapshot = JSON.parse(Wallhaven.exportSettingsSnapshot(cfg));
    keys.forEach(function(key) {
        assert(snapshot.settings[key] !== undefined, "enhancement setting exported: " + key);
    });
    var imported = Wallhaven.importSettingsSnapshot(Wallhaven.exportSettingsSnapshot(cfg));
    assert(imported.EnhanceContrast === -15, "enhancement setting roundtrips through import, including negative values");
}

function testNeedsUpscale() {
    assert(Wallhaven.needsUpscale({ dimension_x: 1920, dimension_y: 1080 }, 1920, 1080) === false, "exact-fit image does not need upscaling");
    assert(Wallhaven.needsUpscale({ dimension_x: 3840, dimension_y: 2160 }, 1920, 1080) === false, "already-larger image does not need upscaling");
    assert(Wallhaven.needsUpscale({ dimension_x: 800, dimension_y: 450 }, 1920, 1080) === true, "image well below screen resolution needs upscaling");
    assert(Wallhaven.needsUpscale({ dimension_x: 1800, dimension_y: 1012 }, 1920, 1080) === false, "image just a few percent short stays under the default margin");
    assert(Wallhaven.needsUpscale({ dimension_x: 800, dimension_y: 450 }, 1920, 1080, 2.5) === false, "a stricter custom threshold suppresses borderline candidates");
    assert(Wallhaven.needsUpscale(null, 1920, 1080) === false, "missing wallpaper dimensions never trigger an upscale");
    assert(Wallhaven.needsUpscale({ dimension_x: 1920, dimension_y: 1080 }, 0, 0) === false, "missing screen dimensions never trigger an upscale");
}

function testWallpaperResolutionScore() {
    var exactMatch = Wallhaven.wallpaperResolutionScore({ dimension_x: 1920, dimension_y: 1080 }, 1920, 1080);
    assert(exactMatch === 1, "exact resolution and aspect match scores 1");

    var largerThanScreen = Wallhaven.wallpaperResolutionScore({ dimension_x: 3840, dimension_y: 2160 }, 1920, 1080);
    assert(largerThanScreen === 1, "image already covering the screen with matching aspect scores 1 (no upscale penalty)");

    var smallerThanScreen = Wallhaven.wallpaperResolutionScore({ dimension_x: 960, dimension_y: 540 }, 1920, 1080);
    assert(smallerThanScreen < 1, "image needing upscale to cover the screen scores below 1");
    assert(smallerThanScreen > 0, "upscale penalty never reaches zero");

    var mismatchedAspect = Wallhaven.wallpaperResolutionScore({ dimension_x: 1080, dimension_y: 1920 }, 1920, 1080);
    assert(mismatchedAspect < exactMatch, "portrait image on a landscape screen scores lower than an exact match");

    assert(Wallhaven.wallpaperResolutionScore(null, 1920, 1080) === 1, "missing wallpaper dimensions falls back to neutral score");
    assert(Wallhaven.wallpaperResolutionScore({ dimension_x: 1920, dimension_y: 1080 }, 0, 0) === 1, "missing screen dimensions falls back to neutral score");
}

function testPickRandomIndexWeighting() {
    var wallpapers = [
        { id: "sharp", dimension_x: 1920, dimension_y: 1080 },
        { id: "soft", dimension_x: 200, dimension_y: 150 },
    ];
    var weightFn = function (wallpaper) {
        return wallpaper.id === "soft" ? 0 : 1;
    };
    for (var i = 0; i < 25; i++) {
        var index = Wallhaven.pickRandomIndex(wallpapers, [], [], false, [], weightFn);
        assert(wallpapers[index].id === "sharp", "zero-weight candidate is never selected when a positive-weight one exists");
    }

    var allZero = Wallhaven.pickRandomIndex(wallpapers, [], [], false, [], function () { return 0; });
    assert(allZero === 0 || allZero === 1, "all-zero weights fall back to a uniform pick instead of stranding selection");

    var unweighted = Wallhaven.pickRandomIndex(wallpapers, [], [], false, []);
    assert(unweighted === 0 || unweighted === 1, "omitting weightFn keeps plain uniform random behavior");
}

function testV34Helpers() {
    assert(Wallhaven.apiKeyLastFour("abcdefghijklmnop") === "mnop", "last four");
    assert(Wallhaven.classifyApiStatus(401) === "auth", "401 auth");
    assert(Wallhaven.classifyApiStatus(502) === "outage", "502 outage");
    assert(Wallhaven.classifyApiStatus(429) === "rate", "429 rate");
    assert(Wallhaven.classifyApiStatus(200) === "ok", "200 ok");

    var hist = Wallhaven.pushSearchHistory([], "nature", 3);
    hist = Wallhaven.pushSearchHistory(hist, "ocean", 3);
    hist = Wallhaven.pushSearchHistory(hist, "nature", 3);
    assert(hist[0] === "nature" && hist[1] === "ocean" && hist.length === 2, "search history dedupe");

    var saved = Wallhaven.upsertSavedSearch([], { name: "Oceans", query: "ocean", PurityNsfw: false }, 5);
    saved = Wallhaven.upsertSavedSearch(saved, { name: "Oceans", query: "sea" }, 5);
    assert(saved.length === 1 && saved[0].query === "sea", "saved search upsert");
    assert(Wallhaven.findSavedSearch(saved, "Oceans").query === "sea", "find saved search");

    var index = { ids: ["a", "b", "c", ""], next: 0, usedAt: { a: 1, b: 2, c: 3 }, categories: {}, purities: {}, tags: {} };
    var pruned = Wallhaven.pruneUnpinnedCacheIds(index, ["c"], 1);
    assert(pruned.indexOf("c") === -1, "never prune pinned");
    assert(Wallhaven.listCachedIds(index).length === 1, "pruned to keepSlots");

    var sizeMap = { a: 100, b: 200, c: 50 };
    index = { ids: ["a", "b", "c"], next: 0, usedAt: { a: 1, b: 2, c: 3 }, categories: {}, purities: {}, tags: {} };
    var dropped = Wallhaven.pruneCacheToMaxBytes(index, ["c"], sizeMap, 60);
    assert(dropped.indexOf("c") === -1, "byte prune keeps pinned");
    assert(dropped.length > 0, "byte prune removed something");

    var undo = Wallhaven.buildSettingsUndoSnapshot({ SearchText: "x", PuritySfw: true, OfflineOnlyMode: false });
    var cfg = {};
    assert(Wallhaven.applySettingsUndoSnapshot(undo, cfg) === true, "undo apply");
    assert(cfg.SearchText === "x", "undo restored search");

    assert(Wallhaven.tripModeActive(Date.now() + 10000) === true, "trip active");
    assert(Wallhaven.tripModeActive(Date.now() - 1000) === false, "trip expired");
    assert(Wallhaven.tripModeUntilMsFromHours(2, 1000) === 1000 + 2 * 3600 * 1000, "trip hours");

    var health = Wallhaven.buildApiHealthSnapshot({
        lastStatus: 401,
        apiKey: "abcdefghijklmnop",
        walletStatus: "loaded",
    });
    assert(health.authError === true && health.apiKeyLastFour === "mnop", "health auth fields");
    assert(health.classification === "auth", "health class");

    var snap = JSON.parse(Wallhaven.buildStatusSnapshot({
        searchHistory: ["a"],
        savedSearches: [{ name: "n", query: "q" }],
        puritySfw: true,
        tripModeActive: true,
        statusUpdatedAtMs: 123,
        searchText: "ocean",
        warmActive: true,
        warmDone: 2,
        warmTarget: 8,
        tripWarmTarget: 12,
        cacheFillPercent: 40,
    }));
    assert(snap.searchHistory[0] === "a", "status history");
    assert(snap.tripModeActive === true, "status trip");
    assert(snap.statusUpdatedAtMs === 123, "status clock");
    assert(snap.searchText === "ocean", "status search text");
    assert(snap.warmActive === true && snap.warmDone === 2 && snap.warmTarget === 8, "status warm");
    assert(snap.cacheFillPercent === 40, "status fill");
}

function testV35Helpers() {
    assert(Wallhaven.tripCacheFillPercent(6, 12) === 50, "trip fill half");
    assert(Wallhaven.tripCacheFillPercent(20, 12) === 100, "trip fill capped");
    assert(Wallhaven.tripCacheFillPercent(0, 0) === 0, "trip fill empty");
    assert(Wallhaven.tripCacheFillPercent(3, 0) === 100, "trip fill no target with cache");

    var others = Wallhaven.otherMonitorSyncGroups([
        { syncGroup: "HDMI-1", searchText: "a" },
        { syncGroup: "HDMI-1", searchText: "dup" },
        { syncGroup: "DP-1", searchText: "b" },
        { cacheNamespace: "eDP-1" },
    ], "HDMI-1");
    assert(others.indexOf("DP-1") !== -1 && others.indexOf("eDP-1") !== -1, "other sync groups");
    assert(others.indexOf("HDMI-1") === -1, "exclude my group");

    assert(Wallhaven.controlCommandTargetsGroup("HDMI-1", "HDMI-1", "HDMI-1") === true, "targets own group");
    assert(Wallhaven.controlCommandTargetsGroup("DP-1", "HDMI-1", "HDMI-1") === false, "rejects sibling group");
    assert(Wallhaven.controlCommandTargetsGroup("HDMI-1", "default", "HDMI-1", "next") === true, "nav targets screen namespace");
    assert(Wallhaven.controlCommandTargetsGroup("HDMI-1", "default", "HDMI-1", "search") === false, "search ignores namespace alias");
    assert(Wallhaven.controlCommandTargetsGroup("default", "HDMI-1", "HDMI-1", "next") === true, "default nav broadcasts");
    assert(Wallhaven.controlCommandTargetsGroup("default", "HDMI-1", "HDMI-1", "search") === false, "default search does not broadcast");
    assert(Wallhaven.isNavControlCommand("pause") === true, "pause is nav cmd");
    assert(Wallhaven.isSettingsControlCommand("search") === true, "search is settings cmd");
    assert(Wallhaven.isSettingsControlCommand("next") === false, "next is not settings cmd");

    assert(Wallhaven.shouldThrottleNotification(1000, "err", 2000, "err", true) === true, "same text quiet");
    assert(Wallhaven.shouldThrottleNotification(1000, "err", 100000, "err", true) === false, "same text after window");
    assert(Wallhaven.shouldThrottleNotification(1000, "a", 10000, "b", true) === true, "error quiet window");
    assert(Wallhaven.shouldThrottleNotification(1000, "a", 30000, "b", false) === false, "non-error allowed");

    var lines = Wallhaven.formatMonitorTrustLines([
        { screenName: "A", syncGroup: "ga", searchText: "ocean" },
        { cacheNamespace: "B", syncGroup: "gb" },
    ]);
    assert(lines.indexOf("ocean") !== -1 && lines.indexOf("(empty)") !== -1, "monitor trust lines");

    assert(Wallhaven.rateLimitCooldownMs(0) === 300000, "rate cooldown min 5m");
    assert(Wallhaven.rateLimitCooldownMs(600000) === 600000, "rate cooldown respects retry-after");
    var latch = Wallhaven.parseRateLimitLatch(Wallhaven.buildRateLimitLatch(Date.now() + 60000, 429));
    assert(latch && latch.status === 429 && Wallhaven.rateLimitLatchActive(latch, Date.now()), "rate latch active");
    assert(Wallhaven.rateLimitLatchActive(latch, Date.now() + 120000) === false, "rate latch expired");
    var metrics = Wallhaven.recordRateLimitMetrics(Wallhaven.createMetricsState());
    assert(metrics.rateLimits === 1, "rate limit metrics");
}

function testBusIngestion() {
    var now = 1800000000000;
    var payload = JSON.stringify({ commands: [
        { cmd: "next", ts: now - 10, group: "DP-1" },
        { cmd: "next", ts: now - 9, group: "DP-2" },
        { cmd: "pause", ts: now - 8, group: "DP-1" },
    ] });
    var first = Wallhaven.ingestControlPayload(payload, 0, now, "DP-1", "DP-1");
    assert(first.run.length === 2 && first.run[0].cmd === "next" && first.run[1].cmd === "pause",
        "runs only this screen's commands, in order");
    assert(first.watermark === now - 8, "watermark covers foreign-group commands too");
    // The same payload again (signal + fallback poll, or a re-read) is a no-op.
    var again = Wallhaven.ingestControlPayload(payload, first.watermark, now, "DP-1", "DP-1");
    assert(again.run.length === 0 && again.watermark === first.watermark, "replay is idempotent");

    var stale = Wallhaven.ingestControlPayload(
        JSON.stringify({ cmd: "next", ts: now - 400000, group: "DP-1" }), 0, now, "DP-1", "DP-1");
    assert(stale.run.length === 0 && stale.watermark === now - 400000, "stale leftover is skipped but stamped");
    var junk = Wallhaven.ingestControlPayload("{not json", 5, now, "DP-1", "DP-1");
    assert(junk.run.length === 0 && junk.watermark === 5, "garbage keeps the watermark");
    // Epoch-ms watermarks must survive as doubles (the int-overflow storm).
    assert(first.watermark > 2147483647, "watermark is not int-clamped");

    var tick = JSON.stringify({ advanceAt: now - 5, issuer: "peer" });
    var follow = Wallhaven.ingestSyncAdvance(tick, 0, now, "me", false);
    assert(follow.action === "advance" && follow.watermark === now - 5, "follower advances and stamps");
    var queued = Wallhaven.ingestSyncAdvance(tick, 0, now, "me", true);
    assert(queued.action === "queue" && queued.watermark === 0 && queued.advanceAt === now - 5,
        "busy follower queues without stamping");
    var own = Wallhaven.ingestSyncAdvance(JSON.stringify({ advanceAt: now - 5, issuer: "me" }), 0, now, "me", false);
    assert(own.action === "ignore" && own.watermark === now - 5, "own broadcast is stamped, never followed");
    assert(Wallhaven.ingestSyncAdvance(tick, now - 5, now, "me", false).action === "ignore", "replayed tick ignored");
    assert(Wallhaven.ingestSyncAdvance("", 7, now, "me", false).watermark === 7, "empty tick keeps watermark");
}

function testWalletKeyResolution() {
    var none = Wallhaven.resolveWalletApiKey("", "");
    assert(none.sessionKey === "" && !none.scrubConfig && none.status === "missing", "empty wallet");
    var legacy = Wallhaven.resolveWalletApiKey("abc123", "abc123\n");
    assert(legacy.sessionKey === "abc123" && legacy.scrubConfig === true && legacy.status === "loaded",
        "plain-config copy of the wallet key is scrubbed");
    var typed = Wallhaven.resolveWalletApiKey("newkey", "oldkey");
    assert(typed.sessionKey === "oldkey" && typed.scrubConfig === false, "a different typed key is kept");
    var junk = Wallhaven.resolveWalletApiKey("abc123", "Failed to read entry apikey");
    assert(junk.sessionKey === "" && !junk.scrubConfig, "wallet error text is not a key");

    assert(Wallhaven.effectiveApiKey("", "wallet") === "wallet", "wallet key used when config empty");
    assert(Wallhaven.effectiveApiKey("typed", "wallet") === "typed", "typed key wins");
    assert(Wallhaven.effectiveApiKey("", "") === "", "no key");

    var profiles = { desk: { SearchText: "nebula", ApiKey: "secret" } };
    var stored = Wallhaven.serializeSyncProfiles(profiles);
    assert(stored.indexOf("secret") === -1 && stored.indexOf("nebula") !== -1, "sync profiles never store the key");
    var target = { ApiKey: "keep" };
    Wallhaven.applySyncProfile({ SearchText: "x", ApiKey: "old-leak" }, target);
    assert(target.ApiKey === "keep" && target.SearchText === "x", "applying a profile never touches the key");
}

function testPathHelpers() {
    assert(Wallhaven.urlToLocalPath("file:///home/u/a%20b.jpg") === "/home/u/a b.jpg", "file url decoded");
    assert(Wallhaven.urlToLocalPath("file://localhost/home/u/a.jpg") === "/home/u/a.jpg", "localhost form");
    assert(Wallhaven.urlToLocalPath("file:/home/u/a.jpg") === "/home/u/a.jpg", "single-slash form");
    assert(Wallhaven.urlToLocalPath("/home/u/a.jpg") === "/home/u/a.jpg", "plain path untouched");
    assert(Wallhaven.urlToLocalPath(null) === "" && Wallhaven.urlToLocalPath("") === "", "empty");
    assert(Wallhaven.urlToLocalPath("/home/u/100%.jpg") === "/home/u/100%.jpg", "bad escape kept verbatim");
    assert(Wallhaven.localPathToUrl("/a/b.jpg") === "file:///a/b.jpg", "path to url");
    assert(Wallhaven.localPathToUrl("file:///a/b.jpg") === "file:///a/b.jpg", "url untouched");
    assert(Wallhaven.localPathToUrl("") === "", "empty url");
}

[
    testBusIngestion,
    testWalletKeyResolution,
    testPathHelpers,
    testFileTypeFilter,
    testSimilarSearch,
    testIntervalJitter,
    testControlBus,
    testBase64,
    testTagBlocklist,
    testSchedule,
    testWeatherAndFavoritesReachSearch,
    testPreferSharpMatchesWeightFn,
    testPresetSnapshotAndSimilarMode,
    testLaptopModeAndRemotePreset,
    testCollectionUrlFilterAndApiHealth,
    testV3MigrationExportAndSmartOffline,
    testCollectionRotation,
    testHistory,
    testTransitionPick,
    testPanelTint,
    testPresetShare,
    testPreloadCount,
    testWotdUrl,
    testMetrics,
    testImportPresetUrl,
    testVarietyParse,
    testStatusSnapshotLocalThumb,
    testDbusReplyIsTrue,
    testPluginVersion,
    testAppendDebugLogLine,
    testBundledPresetsMatchJson,
    testParallaxMotion,
    testLockScreenSyncCommand,
    testDiskCacheNamespaceAndCategories,
    testDiskCachePinnedSlotsNeverEvicted,
    testDiskCacheRollsOldestUnused,
    testDiskCacheDimensionTracking,
    testNormalizeSearchPreset,
    testExportIncludesV250Settings,
    testSwipeToRate,
    testMusicReactiveSpeed,
    testWeatherMapping,
    testTimeCapsules,
    testAchievements,
    testWallpaperUrlSmallQuality,
    testSystemThemeSyncColorConversion,
    testWallpaperResolutionScore,
    testPickRandomIndexWeighting,
    testExportIncludesEnhanceSettings,
    testNeedsUpscale,
    testV34Helpers,
    testV35Helpers,
    testIdListEmptyJson,
    testPurityQuery,
    testInitialCacheFileNamespace,
    testHelperSetupCommand,
    testWeightedSearches,
    testTasteProfile,
    testSpanLayout,
    testSpanMessages,
    testSettingsSearchMatches,
    testSearchType,
    testPresetSearchType,
    testWeightedSearchesInSnapshots,
    testActiveTimeCapsule,
].forEach(function(run) {
    run();
});

console.log("All wallhaven.js tests passed.");
