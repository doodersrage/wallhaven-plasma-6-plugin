import QtQuick
import "../code/wallhaven.js" as Wallhaven

// The slideshow engine: Wallhaven API requests and retries, picking, history,
// seen/blocked ids, offline and local-folder fallbacks, preloading and
// next/previous. It paints through the wallpaper root (host.showImage) and
// keeps no visual state of its own.
Item {
    id: engine

    required property var host       // wallpaper root (main.qml)
    required property var dbus       // DBusHelper
    required property var apiState   // ApiHealth
    required property var diskCache  // DiskCache
    required property var controlBus // ControlBus
    required property var kenBurns   // KenBurns
    readonly property var cfg: host.cfg

    property var apiData: null
    property string randomSeed: Wallhaven.createRandomSeed()
    property int page: 1
    property int index: 0
    property int lastPage: 0
    property int total: 0
    property int totalShown: 0
    property var usedIndices: []
    property var seenIds: []
    property var blockedIds: []
    property var history: []
    property int historyIndex: -1
    property string searchQuery: ""
    property string favoritesUser: ""
    property string favoritesId: ""
    property bool busy: false
    property string nextPreloadedUrl: ""
    property int cachedApiPage: 0
    property int requestId: 0
    // Weighted searches: the one in use, and where each of the others left off.
    property string activeWeightedSearch: ""
    property var weightedStates: ({})
    // Searches that returned nothing since the last wallpaper was shown.
    property var emptyWeightedSearches: ([])
    property var activeXhrs: []

    function invalidateRequests() {
        requestId++;
        // Each abort settles its request, which removes it from activeXhrs:
        // walk a copy, or every other request is skipped and keeps running.
        var cancelled = activeXhrs.slice();
        activeXhrs = [];
        for (var i = 0; i < cancelled.length; i++) {
            cancelled[i].cancel();
        }
    }

    function endBusy() {
        busy = false;
        host.loading = false;
        // Prefer explicit nav over a pending sync follower — never flush both
        // (that double-advanced and desynced monitors).
        if (host._pendingControlCmd) {
            var pending = host._pendingControlCmd;
            host._pendingControlCmd = null;
            host._pendingSyncAdvance = false;
            host._pendingSyncAdvanceAt = 0;
            Qt.callLater(function() {
                if (!busy) {
                    controlBus.handleControlCommand(pending);
                } else {
                    host._pendingControlCmd = pending;
                }
            });
            return;
        }
        if (host._pendingSyncAdvance) {
            var at = host._pendingSyncAdvanceAt;
            host._pendingSyncAdvance = false;
            host._pendingSyncAdvanceAt = 0;
            if (at > host._lastSyncAdvanceTs) {
                Qt.callLater(function() {
                    if (busy) {
                        // Do not stamp the watermark until the skip actually runs.
                        host._pendingSyncAdvance = true;
                        host._pendingSyncAdvanceAt = Math.max(
                            host._pendingSyncAdvanceAt || 0,
                            at,
                        );
                        return;
                    }
                    host._lastSyncAdvanceTs = Math.max(host._lastSyncAdvanceTs, at);
                    // fromSync=true: do not rebroadcast (echo storm).
                    skipForward(true);
                });
            }
        }
    }

    function stopRetries() {
        retryTimer.stop();
        host._retryOnDone = null;
        host._retryRequestId = 0;
    }

    function resumeRetryFetch() {
        var onDone = host._retryOnDone;
        var expectedId = host._retryRequestId;
        if (!onDone) {
            return;
        }
        if (busy) {
            // One-shot timer used to discard the retry forever while busy.
            retryTimer.interval = 2000;
            retryTimer.restart();
            return;
        }
        // Request was superseded (skip / reset) — drop the deferred retry.
        if (expectedId !== requestId) {
            host._retryOnDone = null;
            host._retryRequestId = 0;
            return;
        }
        if (host.effectiveOfflineOnly()) {
            host._retryOnDone = null;
            host._retryRequestId = 0;
            showOfflineWallpaper(false, true);
            return;
        }
        busy = true;
        host.loading = true;
        fetchApiData(onDone, expectedId);
    }

    function warmCache(count, onDone) {
        count = Math.max(1, Math.min(48, parseInt(count, 10) || 12));
        if (host._warmActive) {
            showStatus(i18n("Cache warm already in progress (%1 / %2).", host._warmDone, host._warmTarget), "info");
            return;
        }
        var warmed = 0;
        var skipped = 0;
        host._warmActive = true;
        host._warmDone = 0;
        host._warmTarget = count;
        host._warmCancelRequested = false;
        host.publishStatus();
        function finishWarm() {
            host._warmActive = false;
            host._warmCancelRequested = false;
            host.publishStatus();
            if (onDone)
                onDone(warmed);
        }
        fetchApiData(function(json) {
            if (!json || !json.data || !json.data.length) {
                showStatus(i18n("Could not warm cache — no API results."), "warn");
                finishWarm();
                return;
            }
            var data = json.data;
            var i = 0;
            function step() {
                if (host._warmCancelRequested) {
                    showStatus(i18n("Cache warm cancelled (%1 new).", warmed), "info");
                    finishWarm();
                    return;
                }
                while (i < data.length && warmed + skipped < count * 3 && warmed < count) {
                    var wp = data[i++];
                    if (!wp || !wp.id) {
                        continue;
                    }
                    var id = String(wp.id);
                    if (Wallhaven.diskCacheSlotForId(host._diskCacheIndex, id) >= 0) {
                        skipped++;
                        continue;
                    }
                    var slot = Wallhaven.allocateDiskCacheSlot(
                        host._diskCacheIndex,
                        id,
                        diskCache.diskCacheMaxSlots(),
                        diskCache.pinnedCacheIds(),
                        wp.category || "",
                        wp.purity || "",
                    );
                    if (slot < 0) {
                        skipped++;
                        continue;
                    }
                    Wallhaven.setDiskCacheDimensions(
                        host._diskCacheIndex,
                        id,
                        wp.dimension_x,
                        wp.dimension_y,
                    );
                    var path = diskCache.diskCacheLocalPath(slot);
                    var url = Wallhaven.wallpaperUrl(wp, cfg.ImageQuality);
                    showStatus(i18n("Warming… %1 / %2", warmed + 1, count), "info");
                    dbus.runArgv([
                        "curl", "-fsSL", "--max-time", "90", "-o", path, url,
                    ], function(reply) {
                        if (host._warmCancelRequested) {
                            // Not verified, so it must not stay in the index.
                            Wallhaven.releaseDiskCacheId(host._diskCacheIndex, id);
                            diskCache.persistDiskCacheIndex();
                            showStatus(i18n("Cache warm cancelled (%1 new).", warmed), "info");
                            finishWarm();
                            return;
                        }
                        var text = String(reply || "").trim();
                        if (text !== "ok") {
                            Wallhaven.releaseDiskCacheId(host._diskCacheIndex, id);
                            diskCache.persistDiskCacheIndex();
                            skipped++;
                            step();
                            return;
                        }
                        dbus.runArgv([
                            "test", "-s", path,
                        ], function(sizeReply) {
                            if (host._warmCancelRequested) {
                                showStatus(i18n("Cache warm cancelled (%1 new).", warmed), "info");
                                finishWarm();
                                return;
                            }
                            var sizeOk = String(sizeReply || "").trim();
                            if (sizeOk !== "ok") {
                                Wallhaven.releaseDiskCacheId(host._diskCacheIndex, id);
                                diskCache.persistDiskCacheIndex();
                                skipped++;
                                step();
                                return;
                            }
                            warmed++;
                            host._warmDone = warmed;
                            diskCache.persistDiskCacheIndex();
                            host.publishStatus();
                            step();
                        });
                    });
                    return;
                }
                showStatus(
                    i18n("Cache warm finished: %1 new, %2 already cached.", warmed, skipped),
                    "info",
                );
                finishWarm();
            }
            step();
        });
    }
    function applyState(state) {
        page = state.page;
        index = state.index;
        usedIndices = state.usedIndices;
        searchQuery = state.searchQuery;
        favoritesUser = state.favoritesUser;
        favoritesId = state.favoritesId;
    }

    function weightedSearches() {
        return host.capsuleSearch ? [] : Wallhaven.weightedSearchesFor(cfg);
    }

    // Pick the search for the next wallpaper. Each search keeps its own page and
    // position; picking per fetched page instead would show ~24 wallpapers of
    // one search in a row.
    function rotateWeightedSearch() {
        emptyWeightedSearches = [];
        var entries = weightedSearches();
        switchWeightedSearch(entries.length ? Wallhaven.pickWeightedSearch(entries, Math.random()) : "");
    }

    // The current weighted search found nothing: move to one not tried yet.
    // False when there is none left, so each search is asked at most once, or
    // when the results are missing because no request may be made.
    function useAnotherWeightedSearch() {
        if (!activeWeightedSearch || host.effectiveOfflineOnly()) {
            return false;
        }
        var tried = emptyWeightedSearches.concat([activeWeightedSearch]);
        var left = weightedSearches().filter(function(entry) {
            return tried.indexOf(entry.query) === -1;
        });
        if (!left.length) {
            // Start over the next time a wallpaper is asked for.
            emptyWeightedSearches = [];
            return false;
        }
        emptyWeightedSearches = tried;
        switchWeightedSearch(Wallhaven.pickWeightedSearch(left, Math.random()));
        // fetchApiData() ended the busy state along with the empty search.
        busy = true;
        host.loading = true;
        return true;
    }

    function switchWeightedSearch(next) {
        if (next === activeWeightedSearch) {
            return;
        }
        if (activeWeightedSearch) {
            weightedStates[activeWeightedSearch] = {
                apiData: apiData, cachedApiPage: cachedApiPage, searchQuery: searchQuery,
                page: page, index: index, lastPage: lastPage, total: total,
                totalShown: totalShown, usedIndices: usedIndices, randomSeed: randomSeed,
            };
        }
        var saved = weightedStates[next] || null;
        activeWeightedSearch = next;
        apiData = saved ? saved.apiData : null;
        cachedApiPage = saved ? saved.cachedApiPage : 0;
        searchQuery = saved ? saved.searchQuery : "";
        page = saved ? saved.page : 1;
        index = saved ? saved.index : 0;
        lastPage = saved ? saved.lastPage : 0;
        total = saved ? saved.total : 0;
        totalShown = saved ? saved.totalShown : 0;
        usedIndices = saved ? saved.usedIndices : [];
        randomSeed = saved ? saved.randomSeed : Wallhaven.createRandomSeed();
    }

    // Follower of a spanned wallpaper: show exactly the leader's image. Going
    // through this screen's cache could pick a differently cropped copy.
    function showSpanWallpaper(id, url) {
        var wallpaper = Wallhaven.makeCachedWallpaper(id);
        host.currentWallpaper = wallpaper;
        host._showingPreviewFallback = false;
        host._pendingWallpaperId = String(id || "");
        host._pendingUsedCache = url.indexOf("file:") === 0;
        host._pendingRemoteUrl = host._pendingUsedCache ? "" : url;
        host.showImage(url, false);
        updateAttribution(wallpaper);
        host.publishStatus();
    }

    function loadBlockedIds() {
        if (!host.configuration) {
            blockedIds = [];
            return;
        }
        blockedIds = Wallhaven.parseBlockedIds(host.configuration.BlockedIdsJson || "[]");
    }

    function persistBlockedIds() {
        if (!host.configuration) {
            return;
        }
        host.configuration.BlockedIdsJson = Wallhaven.serializeBlockedIds(blockedIds);
        host.scheduleConfigWrite();
    }

    function blockId(id) {
        blockedIds = Wallhaven.addBlockedId(blockedIds, id);
        persistBlockedIds();
    }

    function loadSeenIds() {
        if (!host.configuration) {
            return;
        }
        seenIds = Wallhaven.parseSeenIds(host.configuration.SeenIdsJson || "[]");
    }

    function persistSeenIds() {
        if (!host.configuration) {
            return;
        }
        host.configuration.SeenIdsJson = Wallhaven.serializeSeenIds(seenIds);
        host.scheduleConfigWrite();
    }

    function clearSeenIds() {
        seenIds = [];
        persistSeenIds();
    }

    function resetSlideshow() {
        host.acknowledgeSearchSettings();
        stopRetries();
        invalidateRequests();
        endBusy();
        host._fetchRetryCount = 0;
        host._imageErrorCount = 0;
        host._cacheErrorSkipCount = 0;
        activeWeightedSearch = "";
        weightedStates = ({});
        emptyWeightedSearches = [];
        randomSeed = Wallhaven.createRandomSeed();
        page = 1;
        index = 0;
        lastPage = 0;
        total = 0;
        totalShown = 0;
        usedIndices = [];
        // Keep seen IDs across routine resets (rate-limit recovery, interval
        // restarts, plasmashell redeploys). Only clear when the search /
        // filter identity actually changes — otherwise Sortings=views +
        // PreferSharpMatches on a portrait screen re-shows the same top hits.
        var saved = configObject();
        saved.BrowseMode = cfg.BrowseMode;  // a capsule is no reason to forget them
        var fp = Wallhaven.searchDedupeFingerprint(saved);
        if (fp !== host._dedupeFingerprint) {
            host._dedupeFingerprint = fp;
            clearSeenIds();
        }
        history = [];
        historyIndex = -1;
        apiData = null;
        searchQuery = "";
        favoritesUser = "";
        favoritesId = "";
        nextPreloadedUrl = "";
        cachedApiPage = 0;
        if (apiState.isRateLimitedNow() || host._apiOutageOffline) {
            // Stay on the current frame during cooldown — advancing cache on
            // every reset was the visible "jump through wallpapers" symptom.
            if (!host.wallpaperIsVisible()) {
                showOfflineWallpaper(false, true);
            }
            return;
        }
        fetchFreshWallpaper(false);
    }

    function fetchFreshWallpaper(fromHistory) {
        if (host.spanFollowing) {
            return;
        }
        if (host.effectiveOfflineOnly()) {
            // Prefer holding the current image during soft-offline; only pull
            // from cache when the screen would otherwise be empty.
            if (host.wallpaperIsVisible() && (apiState.isRateLimitedNow() || host._apiOutageOffline)) {
                return;
            }
            showOfflineWallpaper(fromHistory, true);
            return;
        }
        if (busy) {
            return;
        }
        if (!activeWeightedSearch) {
            rotateWeightedSearch();
        }
        invalidateRequests();
        busy = true;
        host.loading = true;

        var activeRequest = requestId;

        function finish(wallpaper, url) {
            if (activeRequest !== requestId) {
                return;
            }
            if (!wallpaper || !url) {
                if (tryOfflineFallback(i18n("Could not load wallpaper. Showing cached wallpaper."))) {
                    endBusy();
                    return;
                }
                showStatus(i18n("Could not load wallpaper."), "warn");
                endBusy();
                return;
            }
            markSeen(wallpaper.id);
            if (!fromHistory) {
                pushHistory({
                    wallpaper: wallpaper,
                    url: url,
                    index: index,
                    page: page,
                });
            }
            showStatus("");
            displayWallpaper(wallpaper, url, true);
            notifyRefresh(wallpaper);
            // Before preloading, so what is preloaded is what comes next.
            rotateWeightedSearch();
            preloadNext();
            endBusy();
        }

        function processData(data) {
            if (activeRequest !== requestId) {
                return;
            }
            if (!data || !data.data || !data.data.length) {
                if (useAnotherWeightedSearch()) {
                    fetchApiData(processData, activeRequest);
                    return;
                }
                var emptyMsg = i18n("No wallpapers match your current filters.");
                if (!host.wallpaperIsVisible()) {
                    if (tryOfflineFallback(emptyMsg) || host.bootstrapWallpaperFromCache()) {
                        showStatus(emptyMsg, "warn", true, { notify: false });
                        endBusy();
                        return;
                    }
                }
                showStatus(emptyMsg, "warn", true, { notify: false });
                endBusy();
                return;
            }

            var state = stateObject();
            var wallpaper = Wallhaven.pickWallpaper(configObject(), state, data.data, true);
            if (!wallpaper) {
                var noMoreMsg = i18n("No more wallpapers match your current filters.");
                if (!host.wallpaperIsVisible()) {
                    if (tryOfflineFallback(noMoreMsg) || host.bootstrapWallpaperFromCache()) {
                        showStatus(noMoreMsg, "warn", true, { notify: false });
                        endBusy();
                        return;
                    }
                }
                showStatus(noMoreMsg, "warn", true, { notify: false });
                endBusy();
                return;
            }

            applyState(state);
            totalShown++;
            var url = Wallhaven.wallpaperUrl(wallpaper, cfg.ImageQuality);
            finish(wallpaper, url);
        }

        fetchApiData(processData, activeRequest);
    }

    function configObject() {
        return {
            SearchText: cfg.SearchText,
            // Not cfg.ApiKey: with KWallet the key is only held in memory.
            ApiKey: host.effectiveApiKey,
            BrowseMode: host.effectiveBrowseMode,
            CollectionUser: cfg.CollectionUser,
            CollectionId: cfg.CollectionId,
            Sortings: cfg.Sortings,
            LocalSortings: cfg.LocalSortings,
            Order: cfg.Order,
            CategoryGeneral: cfg.CategoryGeneral,
            CategoryAnime: cfg.CategoryAnime,
            CategoryPeople: cfg.CategoryPeople,
            PuritySfw: cfg.PuritySfw,
            PuritySketchy: cfg.PuritySketchy,
            PurityNsfw: cfg.PurityNsfw,
            MinWidth: cfg.MinWidth,
            MinHeight: cfg.MinHeight,
            Ratio: cfg.Ratio,
            ColorFilter: cfg.ColorFilter,
            TopRange: cfg.TopRange,
            ExactResolutions: cfg.ExactResolutions,
            UseBlacklist: cfg.UseBlacklist,
            DedupEnabled: cfg.DedupEnabled,
            TimeOfDayEnabled: cfg.TimeOfDayEnabled,
            DaySearch: cfg.DaySearch,
            NightSearch: cfg.NightSearch,
            OfflineOnlyMode: cfg.OfflineOnlyMode,
            MeteredCacheOnly: cfg.MeteredCacheOnly,
            FileTypeFilter: cfg.FileTypeFilter,
            TagBlocklistJson: cfg.TagBlocklistJson,
            ScheduleEnabled: cfg.ScheduleEnabled,
            WeekdaySearch: cfg.WeekdaySearch,
            WeekendSearch: cfg.WeekendSearch,
            CollectionRotationEnabled: cfg.CollectionRotationEnabled,
            CollectionRotationJson: cfg.CollectionRotationJson,
            CollectionRotationIndex: cfg.CollectionRotationIndex,
            // A time capsule decides for its day, without touching the settings.
            CapsuleSearch: host.capsuleSearch,
            WallpaperOfDayEnabled: cfg.WallpaperOfDayEnabled && !host.capsuleSearch,
            TagFavoritesJson: cfg.TagFavoritesJson,
            WeightedSearchesEnabled: cfg.WeightedSearchesEnabled,
            WeightedSearches: cfg.WeightedSearches,
            ActiveWeightedSearch: activeWeightedSearch,
            LearnFromLikes: cfg.LearnFromLikes,
            TasteProfileJson: cfg.TasteProfileJson,
            PreferSharpMatches: cfg.PreferSharpMatches,
            WeatherReactiveEnabled: cfg.WeatherReactiveEnabled,
            WeatherTagCache: cfg.WeatherTagCache,
            SimilarSourceId: (host.effectiveBrowseMode === "similar" && host.currentWallpaperId !== "wallpaper")
                ? String(host.currentWallpaperId) : "",
            SmartOfflineEnabled: cfg.SmartOfflineEnabled,
            SmartOfflineDayAware: cfg.SmartOfflineDayAware,
            OfflineTagQuery: cfg.OfflineTagQuery,
            OfflinePlaylistPinnedOnly: cfg.OfflinePlaylistPinnedOnly,
            PinnedCacheIdsJson: cfg.PinnedCacheIdsJson,
            LocalFolderPath: cfg.LocalFolderPath,
            LocalFolderMaxDepth: cfg.LocalFolderMaxDepth,
            LocalFolderExclude: cfg.LocalFolderExclude,
        };
    }

    function stateObject() {
        return {
            page: page,
            index: index,
            seed: randomSeed,
            lastPage: lastPage,
            total: total,
            totalShown: totalShown,
            usedIndices: usedIndices.slice(),
            seenIds: seenIds.slice(),
            blockedIds: blockedIds.slice(),
            screenWidth: Math.round(host.imageAreaWidth) || 1920,
            screenHeight: Math.round(host.imageAreaHeight) || 1080,
            searchQuery: searchQuery,
            favoritesUser: favoritesUser,
            favoritesId: favoritesId,
            systemAccentHex: host.systemAccentHex,
        };
    }

    function showStatus(message, type, autoHide, opts) {
        opts = opts || {};
        type = type || "info";
        host.statusMessage = message;
        host.statusType = type;
        var showBanner = cfg.ShowStatusBanner !== false;
        host.statusVisible = showBanner && message !== "";
        if (autoHide !== false && message !== "" && showBanner) {
            statusHideTimer.restart();
        }
        if (message && (type === "error" || type === "warn") && cfg.NotifyOnError && opts.notify !== false) {
            host.sendSystemNotification(i18n("Wallhaven"), message, true);
        }
        if (message) {
            host.logDebug(type + ": " + message);
        }
    }

    function notifyRefresh(wallpaper) {
        if (wallpaper) {
            host.recordWallpaperViewed();
        }
        if (!cfg.NotifyOnRefresh || !wallpaper) {
            return;
        }
        var resolution = wallpaper.resolution || (wallpaper.dimension_x + "x" + wallpaper.dimension_y);
        var text = i18n("Wallpaper #%1", wallpaper.id);
        if (resolution) {
            text += " · " + resolution;
        }
        host.sendSystemNotification(i18n("Wallhaven"), text, false);
    }

    function scheduleRetry(delayMs, statusCode, onDone, expectedRequestId) {
        var baseSec = Math.max(1, cfg.RetryDelaySec || 15);
        var delay = delayMs;
        if (!delay || delay < 1000) {
            delay = baseSec * 1000;
        }
        delay = Math.max(1000, Math.min(delay, 300000));
        retryTimer.interval = delay;
        var seconds = Math.round(delay / 1000);
        var attempt = host._fetchRetryCount;
        var maxAttempts = Math.max(1, cfg.RetryAttempts || 5);
        // Retries stay on the desktop banner only — multi-monitor used to
        // flood the tray with identical rate-limit / timeout notices.
        var opts = { notify: false };
        var msg;
        if (statusCode === 429) {
            msg = i18n("Rate limited by Wallhaven. Retry %1/%2 in %3s…", attempt, maxAttempts, seconds);
        } else if (statusCode === 0) {
            msg = i18n("Request timed out. Retry %1/%2 in %3s…", attempt, maxAttempts, seconds);
        } else {
            msg = i18n("Request failed (%1). Retry %2/%3 in %4s…", statusCode, attempt, maxAttempts, seconds);
        }
        host._retryOnDone = onDone;
        host._retryRequestId = expectedRequestId;
        // Keep the current wallpaper (or one cached frame) while we back off.
        // Do not advance the slideshow here — retryTimer resumes the same fetch.
        if (engine.tryOfflineFallback(msg)) {
            // tryOfflineFallback already set the combined status banner.
        } else {
            showStatus(msg, "error", false, opts);
        }
        retryTimer.restart();
    }

    function requestJson(url, onSuccess, onError, options) {
        options = options || {};
        var quiet = !!options.quiet;
        var xhr = new XMLHttpRequest();
        var settled = false;
        var cancelling = false;
        var request = {
            cancel: function() {
                cancelling = true;
                try {
                    xhr.abort();
                } catch (e) {
                }
            },
        };
        activeXhrs.push(request);

        function finishXhr() {
            var idx = activeXhrs.indexOf(request);
            if (idx !== -1) {
                activeXhrs.splice(idx, 1);
            }
        }

        function settleError(status, text, rateDelayMs) {
            if (settled) {
                return;
            }
            settled = true;
            finishXhr();
            if (cancelling) {
                // abort() also ends with status 0. Taken for a lost connection,
                // the next connectivity check "reconnected" and changed the
                // wallpaper again. Callers still get to clean up.
                onError(0, "cancelled", 0);
                return;
            }
            // Attribution/detail probes must not drive search outage / latch state.
            if (!quiet) {
                apiState.noteApiResult(status, text);
            } else if (status === 429) {
                // Still honor rate limits discovered via detail fetches.
                apiState.noteApiResult(429, text);
                apiState.enterApiOutageOffline(429, rateDelayMs);
            }
            if (status === 0) {
                host._needsReconnectFetch = true;
                host._connectivityOnline = false;
            }
            onError(status, text, rateDelayMs || 0);
        }

        function settleSuccess(json) {
            if (settled) {
                return;
            }
            settled = true;
            finishXhr();
            if (!quiet) {
                apiState.noteApiResult(200, "");
            }
            onSuccess(json);
        }

        xhr.open("GET", url);
        xhr.setRequestHeader("Accept", "application/json");
        xhr.timeout = Math.max(5, cfg.RequestTimeoutSec || 30) * 1000;
        xhr.ontimeout = function() {
            settleError(0, "timeout");
        };
        xhr.onerror = function() {
            settleError(0, "network error");
        };
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) {
                return;
            }
            if (xhr.status === 200) {
                try {
                    settleSuccess(JSON.parse(xhr.responseText));
                } catch (e) {
                    settleError(0, "invalid json");
                }
            } else {
                var rateDelay = Wallhaven.parseRateLimitDelayMs(xhr, xhr.status);
                settleError(xhr.status, xhr.statusText || "", rateDelay);
            }
        };
        xhr.send();
    }

    function buildBlacklistQuery(callback) {
        var config = configObject();
        if (config.BrowseMode === "similar") {
            var sid = host.currentWallpaperId;
            if (!sid || sid === "wallpaper") {
                showStatus(i18n("More-like-current mode needs a wallpaper on screen first."), "warn");
                searchQuery = "";
                callback();
                return;
            }
            searchQuery = Wallhaven.buildSimilarSearchQuery(sid);
            callback();
            return;
        }
        var base = Wallhaven.getEffectiveSearchText(config);
        if (!config.UseBlacklist || !config.ApiKey) {
            searchQuery = base;
            callback();
            return;
        }
        requestJson(Wallhaven.buildSettingsUrl(config.ApiKey), function(json) {
            var blacklist = json.data && json.data.tag_blacklist ? json.data.tag_blacklist : [];
            var query = base;
            for (var i = 0; i < blacklist.length; i++) {
                if (blacklist[i]) {
                    query += " -" + String(blacklist[i]).trim().replace(/\s+/g, "_");
                }
            }
            searchQuery = query.trim();
            callback();
        }, function() {
            searchQuery = base;
            callback();
        });
    }

    function resolveFavorites(callback) {
        var config = configObject();
        if (!config.ApiKey) {
            showStatus(i18n("API key required for favorites mode."), "error");
            endBusy();
            return;
        }
        requestJson(Wallhaven.buildCollectionsUrl(config.ApiKey), function(json) {
            var favorite = null;
            if (json.data && json.data.length) {
                for (var i = 0; i < json.data.length; i++) {
                    if (json.data[i].label && json.data[i].label.toLowerCase() === "favorites") {
                        favorite = json.data[i];
                        break;
                    }
                }
                if (!favorite) {
                    favorite = json.data[0];
                }
            }
            if (!favorite) {
                showStatus(i18n("No favorites collection found."), "error");
                endBusy();
                return;
            }
            favoritesUser = config.CollectionUser
                || favorite.username
                || (favorite.user && favorite.user.username)
                || favorite.user
                || "";
            favoritesId = String(favorite.id);
            callback();
        }, function(status) {
            showStatus(i18n("Failed to load favorites (%1).", status), "error");
            endBusy();
        });
    }

    function fetchApiData(onDone, expectedRequestId) {
        var config = configObject();
        var fetchRequestId = expectedRequestId !== undefined ? expectedRequestId : requestId;

        // Soft-offline (rate-limit / outage latch) must short-circuit here too —
        // otherwise warmCache and resume paths keep hitting /api/v1.
        if (apiState.isRateLimitedNow() || host._apiOutageOffline || config.OfflineOnlyMode
                || config.BrowseMode === "playlist"
                || config.BrowseMode === "local"
                || (config.MeteredCacheOnly && host.meteredConnection)) {
            onDone(null);
            return;
        }

        function isStale() {
            return fetchRequestId !== requestId;
        }

        function doFetch() {
            if (isStale()) {
                endBusy();
                return;
            }
            var url;
            var collectionUser = config.CollectionUser;
            var collectionId = config.CollectionId;
            if (config.BrowseMode === "collection" && config.CollectionRotationEnabled) {
                var entries = Wallhaven.parseCollectionRotation(config.CollectionRotationJson || "[]");
                var pick = Wallhaven.pickCollectionRotation(
                    entries,
                    config.CollectionRotationIndex || 0,
                );
                if (pick) {
                    collectionUser = pick.entry.user;
                    collectionId = pick.entry.id;
                }
            }
            if (config.BrowseMode === "collection") {
                if (!collectionUser || !collectionId) {
                    showStatus(i18n("Collection username and ID are required."), "error");
                    endBusy();
                    return;
                }
                var rotConfig = configObject();
                rotConfig.CollectionUser = collectionUser;
                rotConfig.CollectionId = collectionId;
                url = Wallhaven.buildCollectionUrl(rotConfig, stateObject());
            } else if (config.BrowseMode === "favorites") {
                url = Wallhaven.buildCollectionUrl(config, stateObject());
            } else {
                url = Wallhaven.buildSearchUrl(config, stateObject());
            }

            requestJson(url, function(json) {
                if (isStale()) {
                    endBusy();
                    return;
                }
                if (!json.data || !json.data.length) {
                    showStatus(i18n("No wallpapers match your current filters."), "warn", true, { notify: false });
                    endBusy();
                    onDone(null);
                    return;
                }
                json.data = Wallhaven.filterWallpapersByBlocklist(json.data, blockedIds);
                if (!json.data.length) {
                    showStatus(i18n("All results are blocked. Clear the blocklist or try another search."), "warn", true, { notify: false });
                    endBusy();
                    onDone(null);
                    return;
                }
                json.data = Wallhaven.filterWallpapersByCategories(json.data, config);
                if (!json.data.length) {
                    showStatus(i18n("No wallpapers match your current filters."), "warn", true, { notify: false });
                    endBusy();
                    onDone(null);
                    return;
                }
                host._fetchRetryCount = 0;
                host._retryOnDone = null;
                host._retryRequestId = 0;
                apiData = json;
                lastPage = json.meta.last_page;
                total = json.meta.total;
                cachedApiPage = page;
                onDone(json);
            }, function(status, text, rateDelayMs) {
                if (isStale()) {
                    // Drop the callback — a newer request owns the UI now.
                    return;
                }
                // Hard outages: stop hammering Wallhaven and stay on cache.
                if (status === 502 || status === 503 || status === 504) {
                    host._retryOnDone = null;
                    apiState.enterApiOutageOffline(status);
                    endBusy();
                    return;
                }
                // Rate limit: soft-offline immediately. Retrying / skipForward
                // storms made the left monitor jump through cache, and a
                // favicon "online" check used to clear that latch every 45s.
                if (status === 429) {
                    host._retryOnDone = null;
                    host._fetchRetryCount = 0;
                    apiState.enterApiOutageOffline(429, rateDelayMs);
                    endBusy();
                    return;
                }
                host._fetchRetryCount++;
                var maxAttempts = Math.max(1, cfg.RetryAttempts || 5);
                var baseSec = Math.max(1, cfg.RetryDelaySec || 15);
                if (host._fetchRetryCount > maxAttempts) {
                    host._retryOnDone = null;
                    if (status === 0 || status >= 500) {
                        apiState.enterApiOutageOffline(status);
                        endBusy();
                        return;
                    }
                    var finalMsg = i18n("Wallhaven request failed after %1 attempts.", maxAttempts);
                    if (status)
                        finalMsg = i18n("Request failed (%1). Showing cached wallpaper.", status);
                    if (engine.tryOfflineFallback(finalMsg)) {
                        return;
                    }
                    showStatus(i18n("Wallhaven request failed after %1 attempts.", maxAttempts), "error");
                    endBusy();
                    return;
                }
                var delay = rateDelayMs > 0
                    ? rateDelayMs
                    : baseSec * 1000 * Math.pow(2, Math.min(host._fetchRetryCount - 1, 3));
                delay = Math.min(delay, 300000);
                // Resume the same onDone after backoff — do not treat this as
                // an empty result set (that produced a false "no match" banner).
                scheduleRetry(delay, status, onDone, fetchRequestId);
                endBusy();
            });
        }

        if (config.BrowseMode === "favorites" && !favoritesId) {
            resolveFavorites(doFetch);
            return;
        }
        if (config.BrowseMode === "search") {
            buildBlacklistQuery(doFetch);
            return;
        }
        doFetch();
    }

    function markSeen(id) {
        if (!cfg.DedupEnabled || !id) {
            return;
        }
        var idStr = String(id);
        if (seenIds.indexOf(idStr) === -1) {
            seenIds.push(idStr);
            if (seenIds.length > 500) {
                seenIds = seenIds.slice(-500);
            }
            persistSeenIds();
        }
    }

    function updateAttribution(wallpaper) {
        if (!wallpaper) {
            host.attributionText = "";
            host._currentTags = "";
            host.syncPreviewMetadata(null);
            return;
        }
        var resolution = wallpaper.resolution || (wallpaper.dimension_x + "x" + wallpaper.dimension_y);
        var link = wallpaper.url || ("https://wallhaven.cc/w/" + wallpaper.id);
        host.attributionText = "Wallhaven #" + wallpaper.id + "\n"
            + resolution + " · " + wallpaper.category + " · " + wallpaper.purity + "\n"
            + link;
        host._currentTags = "";
        host.wallpaperDetailsText = "";
        host.syncPreviewMetadata(wallpaper);

        // Cache-only modes make no requests; the tags saved with the
        // cached file keep copy-tags / like / dislike working.
        if (host.effectiveOfflineOnly()) {
            host._currentTags = Wallhaven.diskCacheTagsForId(host._diskCacheIndex, wallpaper.id);
            return;
        }
        if (!cfg.ShowAttribution && !host.effectiveApiKey) {
            return;
        }
        fetchWallpaperDetails(wallpaper, null);
    }

    // Also used on demand (like/dislike/copy tags/info) when attribution is off
    // and there is no API key, so those actions are not dead on that screen.
    function fetchWallpaperDetails(wallpaper, onDone) {
        var done = function() {
            if (onDone) {
                onDone();
            }
        };
        // Do not probe /w/{id} while rate-limited — those calls were clearing
        // the shared latch on 200 and accelerating the 429 storm. Nor in any
        // other cache-only mode (offline only, playlist, trip, metered).
        if (!wallpaper || !wallpaper.id || host.effectiveOfflineOnly()) {
            done();
            return;
        }
        var resolution = wallpaper.resolution || (wallpaper.dimension_x + "x" + wallpaper.dimension_y);
        var link = wallpaper.url || ("https://wallhaven.cc/w/" + wallpaper.id);

        requestJson(Wallhaven.buildWallpaperUrl(wallpaper.id, host.effectiveApiKey), function(json) {
            // A slow reply must not stamp its tags onto a newer wallpaper.
            if (!json.data || !host.currentWallpaper || String(host.currentWallpaper.id) !== String(wallpaper.id)) {
                done();
                return;
            }
            host._currentTags = Wallhaven.tagsToCopyString(json.data.tags);
            host.wallpaperDetailsText = Wallhaven.formatWallpaperDetails(wallpaper, json.data);
            host.wallpaperDetailsResolution = resolution;
            host.wallpaperDetailsPurity = String(json.data.purity || wallpaper.purity || "");
            host.wallpaperDetailsCategory = String(json.data.category || wallpaper.category || "");
            host.publishStatus();
            if (host.configuration) {
                host.configuration.PreviewWallpaperDetails = host.wallpaperDetailsText;
                host.scheduleConfigWrite();
            }
            var tint = Wallhaven.dominantColorFromWallhaven(json.data.colors);
            if (tint) {
                host.writePanelTint(tint, wallpaper.id);
                host.applySmartColorFilter(tint);
            }
            var tags = Wallhaven.formatTags(json.data.tags);
            if (tags) {
                host.attributionText = "Wallhaven #" + wallpaper.id + "\n"
                    + resolution + " · " + wallpaper.category + " · " + wallpaper.purity + "\n"
                    + tags + "\n" + link;
                host.syncPreviewMetadata(wallpaper);
            }
            done();
        }, done, { quiet: true });
    }

    function displayWallpaper(wallpaper, url, immediate) {
        if (!url) {
            return false;
        }
        host.currentWallpaper = wallpaper;
        host._pendingRemoteUrl = url;
        host._pendingWallpaperId = wallpaper && wallpaper.id ? String(wallpaper.id) : "";
        var source = diskCache.resolveImageSource(wallpaper, url);
        if (!source) {
            // Soft-offline with no local file — caller should pick another id.
            return false;
        }
        host._showingPreviewFallback = false;
        host._pendingUsedCache = source.indexOf("file:") === 0;
        host._metrics = Wallhaven.recordFetchMetrics(host._metrics, 0, host._pendingUsedCache);
        host.showImage(source, immediate);
        host.announceSpan(wallpaper && wallpaper.id, source);
        updateAttribution(wallpaper);
        host.writeVarietyMetadata(wallpaper, url);
        host.publishStatus();
        kenBurns.restart();
        return true;
    }

    function pushHistory(entry) {
        history = history.slice(0, historyIndex + 1);
        history.push(entry);
        if (history.length > 50) {
            history.shift();
            historyIndex--;
        }
        historyIndex = history.length - 1;
        if (entry && entry.wallpaper) {
            host.persistWallpaperHistory(entry.wallpaper);
        }
    }

    function maybeAdvanceCollectionRotation() {
        if (host.effectiveBrowseMode !== "collection" || !cfg.CollectionRotationEnabled || !host.configuration) {
            return;
        }
        var entries = Wallhaven.parseCollectionRotation(cfg.CollectionRotationJson || "[]");
        if (entries.length < 2) {
            return;
        }
        var next = ((cfg.CollectionRotationIndex || 0) + 1) % entries.length;
        host.configuration.CollectionRotationIndex = next;
        host.scheduleConfigWrite();
        apiData = null;
        cachedApiPage = 0;
        page = 1;
        index = 0;
    }

    function tryOfflineFallback(statusOverride) {
        if (!cfg.DiskCacheEnabled) {
            return false;
        }
        if (!cfg.OfflineCacheFallback && !host.effectiveOfflineOnly()) {
            return false;
        }
        // Keep the current wallpaper during retries/outages only when it is
        // actually visible — a stale Error/blank currentUrl used to block
        // cache cycling and leave the desktop empty.
        var currentSrc = String(host.currentUrl || "");
        if (currentSrc && host.wallpaperIsVisible()) {
            if (statusOverride) {
                showStatus(statusOverride, "error", false, { notify: false });
            }
            endBusy();
            return true;
        }
        if (showNextCachedWallpaper(true, false, statusOverride || "")) {
            endBusy();
            return true;
        }
        return false;
    }

    function showNextCachedWallpaper(immediate, fromHistory, statusOverride) {
        var now = Date.now();
        // Error/recovery paths used to call this in a tight loop under 429
        // soft-offline and burn through the whole disk cache in seconds.
        // Throttle whenever a recovery override is provided (including "").
        // Normal offline slideshow ticks omit the 3rd arg (undefined).
        if (Wallhaven.shouldThrottleCacheAdvance(
                fromHistory, statusOverride, host._lastCacheAdvanceMs, now, 3000)) {
            // Not a successful advance — callers must not burn skip budget.
            return false;
        }
        var config = configObject();
        var attempts = 0;
        var maxAttempts = 12;
        while (attempts < maxAttempts) {
            attempts++;
            var pick = Wallhaven.pickSmartCachedId(
                host._diskCacheIndex,
                config,
                host._offlineCacheCursor,
                seenIds,
            );
            if (!pick.id) {
                return false;
            }
            host._offlineCacheCursor = pick.cursor;
            var id = pick.id;
            var wp = Wallhaven.makeCachedWallpaper(id);
            var remote = Wallhaven.thumbUrlForId(id);
            // Probe resolve before committing history / status — soft-offline
            // skips ids that have no local file instead of painting a remote URL.
            if (!diskCache.resolveImageSource(wp, remote)) {
                markSeen(id);
                continue;
            }
            host._lastCacheAdvanceMs = now;
            if (statusOverride) {
                showStatus(statusOverride, "error", false, { notify: false });
            } else if (host.effectiveBrowseMode === "playlist") {
                showStatus(i18n("Playlist — cached wallpaper."), "info");
            } else if (cfg.OfflineOnlyMode) {
                showStatus(i18n("Offline mode — showing cached wallpaper."), "info");
            } else {
                showStatus(i18n("Showing cached wallpaper (offline)."), "warn", true, { notify: false });
            }
            markSeen(id);
            if (!fromHistory) {
                pushHistory({
                    wallpaper: wp,
                    url: remote,
                    index: index,
                    page: page,
                });
            }
            // Always immediate while soft-offline — transitions + error retries raced.
            if (!displayWallpaper(wp, remote, true)) {
                continue;
            }
            notifyRefresh(wp);
            return true;
        }
        return false;
    }

    function showOfflineWallpaper(fromHistory, immediate) {
        if (host.spanFollowing) {
            return;
        }
        if (busy) {
            return;
        }
        if (host.effectiveBrowseMode === "local") {
            showLocalFolderWallpaper(fromHistory, immediate);
            return;
        }
        busy = true;
        host.loading = true;
        if (!showNextCachedWallpaper(immediate !== false, fromHistory)) {
            var emptyMsg = host.effectiveBrowseMode === "playlist"
                ? (cfg.OfflinePlaylistPinnedOnly
                    ? i18n("Playlist is empty — pin wallpapers in the disk cache first.")
                    : i18n("Playlist is empty — enable disk cache and download some wallpapers first."))
                : i18n("No cached wallpapers available.");
            showStatus(emptyMsg, "warn");
            if ((cfg.OfflineOnlyMode || host.effectiveBrowseMode === "playlist") && cfg.NotifyOnError) {
                host.sendSystemNotification(
                    i18n("Wallhaven"),
                    emptyMsg,
                    true,
                );
            }
        }
        endBusy();
    }

    function showLocalFolderWallpaper(fromHistory, immediate) {
        if (busy) {
            return;
        }
        busy = true;
        host.loading = true;
        var folder = String(cfg.LocalFolderPath || "").trim();
        if (!folder) {
            showStatus(i18n("Set a local folder path in Source settings."), "warn");
            endBusy();
            return;
        }
        dbus.listImageFiles(folder, cfg.LocalFolderMaxDepth, cfg.LocalFolderExclude, function(raw) {
            var paths = [];
            try {
                paths = Wallhaven.listLocalImagePaths(
                    JSON.parse(raw || "[]"),
                    cfg.LocalFolderExclude,
                );
                paths = Wallhaven.orderLocalImagePaths(paths, cfg.LocalSortings);
            } catch (e) {
                paths = [];
            }
            host._localImagePaths = paths;
            if (!paths.length) {
                showStatus(i18n("No images found in the local folder."), "warn");
                endBusy();
                return;
            }
            if (cfg.LocalSortings === "random") {
                host._localCursor = Math.floor(Math.random() * paths.length);
            } else {
                host._localCursor = (host._localCursor + 1) % paths.length;
            }
            var path = paths[host._localCursor];
            var id = "local-" + String(host._localCursor);
            var wp = {
                id: id,
                path: path,
                url: "file://" + path,
                category: "local",
                purity: "sfw",
                dimension_x: 0,
                dimension_y: 0,
            };
            showStatus(i18n("Local folder wallpaper."), "info");
            if (!fromHistory) {
                pushHistory({
                    wallpaper: wp,
                    url: "file://" + path,
                    index: index,
                    page: page,
                });
            }
            displayWallpaper(wp, "file://" + path, immediate !== false);
            notifyRefresh(wp);
            endBusy();
        });
    }

    function retryAfterReconnect() {
        if (busy) {
            return;
        }
        if (cfg.OfflineOnlyMode) {
            host.ensureWallpaperVisible("reconnect-offline");
            return;
        }
        host._needsReconnectFetch = false;
        showStatus(i18n("Network restored. Resuming…"), "info");
        // Prefer a visible cached frame over advancing into a flaky post-sleep
        // network fetch (that used to leave monitors blank).
        if (!host.wallpaperIsVisible()) {
            if (!host.bootstrapWallpaperFromCache()) {
                fetchFreshWallpaper(false);
                return;
            }
        } else {
            host.reloadCurrentImage();
        }
        if (apiState.isRateLimitedNow() || host._apiOutageOffline) {
            return;
        }
        // Soft online refresh once a frame is on screen.
        Qt.callLater(function() {
            if (!busy && !host.effectiveOfflineOnly()) {
                fetchFreshWallpaper(false);
            }
        });
    }

    function preloadUrl(url) {
        if (!url) {
            return;
        }
        if (url !== nextPreloadedUrl) {
            nextPreloadedUrl = url;
            preloadImage.source = url;
        }
    }

    function preloadNext() {
        if (!apiData || !apiData.data || !apiData.data.length) {
            preloadImage2.source = "";
            return;
        }
        var state = stateObject();
        var count = Wallhaven.computePreloadCount(
            cfg,
            host._connectivityOnline,
            host.meteredConnection,
        );
        if (count <= 0) {
            preloadImage.source = "";
            preloadImage2.source = "";
            nextPreloadedUrl = "";
            return;
        }
        var ahead = Wallhaven.peekAheadWallpapers(configObject(), state, apiData.data, count);
        var urls = [];
        for (var i = 0; i < ahead.length; i++) {
            var remote = Wallhaven.wallpaperUrl(ahead[i], cfg.ImageQuality);
            var source = diskCache.resolveImageSource(ahead[i], remote);
            if (source && urls.indexOf(source) === -1) {
                urls.push(source);
            }
        }
        if (urls.length > 0) {
            preloadUrl(urls[0]);
        } else {
            preloadImage.source = "";
            nextPreloadedUrl = "";
        }
        preloadImage2.source = urls.length > 1 ? urls[1] : "";
    }

    function advanceToNextPage() {
        page++;
        var wrapped = false;
        if (lastPage > 0 && page > lastPage) {
            page = 1;
            randomSeed = Wallhaven.createRandomSeed();
            wrapped = true;
        }
        index = 0;
        usedIndices = [];
        // Only clear dedup when the catalog wraps, so duplicates stay avoided across pages.
        if (wrapped) {
            clearSeenIds();
        }
        apiData = null;
        cachedApiPage = 0;
    }

    function skipForward(fromSync) {
        stopRetries();
        // This advance satisfies queued nav/sync — clear without endBusy()
        // re-scheduling a second skip.
        host._pendingControlCmd = null;
        if (host._pendingSyncAdvance) {
            var pendingAt = host._pendingSyncAdvanceAt;
            host._pendingSyncAdvance = false;
            host._pendingSyncAdvanceAt = 0;
            if (pendingAt > host._lastSyncAdvanceTs) {
                host._lastSyncAdvanceTs = pendingAt;
            }
        }
        busy = false;
        host.loading = false;
        if (host.spanFollowing) {
            if (!fromSync) {
                host.requestSpanNext();
            }
            return;
        }
        host.noteSpanAdvance();
        // Followers must not rebroadcast — that ping-ponged sync ticks forever.
        if (Wallhaven.shouldBroadcastSyncAdvance(fromSync)) {
            controlBus.broadcastSyncAdvance();
        }
        maybeAdvanceCollectionRotation();
        if (host.effectiveOfflineOnly()) {
            // During rate-limit cooldown, interval advances may rotate cache at
            // the normal slideshow pace — that is intentional. Rapid callers
            // (reset loops) are gated in fetchFreshWallpaper/resetSlideshow.
            showStatus(i18n("Loading next cached wallpaper…"), "info");
            showOfflineWallpaper(false, true);
            return;
        }
        showStatus(i18n("Loading next wallpaper…"), "info");
        nextWallpaper(false);
    }

    function nextWallpaper(fromHistory) {
        if (host.spanFollowing) {
            return;
        }
        if (host.effectiveOfflineOnly()) {
            showOfflineWallpaper(fromHistory, false);
            return;
        }
        if (busy) {
            return;
        }
        if (!activeWeightedSearch) {
            rotateWeightedSearch();
        }
        invalidateRequests();
        busy = true;
        host.loading = true;

        var activeRequest = requestId;

        function finish(wallpaper, url) {
            if (activeRequest !== requestId) {
                return;
            }
            if (!wallpaper || !url) {
                if (tryOfflineFallback(i18n("Could not load the next wallpaper. Showing cached wallpaper."))) {
                    endBusy();
                    return;
                }
                showStatus(i18n("Could not load the next wallpaper."), "warn");
                endBusy();
                return;
            }
            markSeen(wallpaper.id);
            if (!fromHistory) {
                pushHistory({
                    wallpaper: wallpaper,
                    url: url,
                    index: index,
                    page: page,
                });
            }
            showStatus("");
            displayWallpaper(wallpaper, url, false);
            notifyRefresh(wallpaper);
            // Before preloading, so what is preloaded is what comes next.
            rotateWeightedSearch();
            preloadNext();
            endBusy();
        }

        function processData(data, depth) {
            if (activeRequest !== requestId) {
                return;
            }
            if (!data || !data.data || !data.data.length) {
                if (useAnotherWeightedSearch()) {
                    if (apiData && apiData.data && apiData.data.length && cachedApiPage === page) {
                        processData(apiData, 0);
                    } else {
                        fetchApiData(function(otherData) {
                            processData(otherData, 0);
                        }, activeRequest);
                    }
                    return;
                }
                if (depth > 0 && activeRequest === requestId) {
                    showStatus(i18n("No more wallpapers match your current filters."), "warn");
                }
                endBusy();
                return;
            }

            depth = depth || 0;
            var state = stateObject();
            var result = Wallhaven.pickNextWallpaper(configObject(), state, data.data);

            if (!result.wallpaper) {
                if (depth >= 20) {
                    clearSeenIds();
                    showStatus(i18n("No more wallpapers match your current filters."), "warn");
                    endBusy();
                    return;
                }
                advanceToNextPage();
                fetchApiData(function(nextData) {
                    processData(nextData, depth + 1);
                }, activeRequest);
                return;
            }

            Wallhaven.updatePageState(configObject(), state, data.data.length);
            if (state.needsNewSeed) {
                randomSeed = Wallhaven.createRandomSeed();
                apiData = null;
                cachedApiPage = 0;
            }
            if (state.needsSeenClear) {
                clearSeenIds();
            }
            applyState(state);
            totalShown++;

            if (cachedApiPage !== page) {
                apiData = null;
                cachedApiPage = 0;
            }

            var url = Wallhaven.wallpaperUrl(result.wallpaper, cfg.ImageQuality);
            finish(result.wallpaper, url);
        }

        if (apiData && apiData.data && apiData.data.length && cachedApiPage === page) {
            processData(apiData, 0);
            return;
        }
        fetchApiData(function(data) {
            processData(data, 0);
        }, activeRequest);
    }

    function previousWallpaper() {
        if (host.spanFollowing) {
            showStatus(i18n("Spanned wallpaper: go back on the main (top-left) screen."), "info");
            return;
        }
        if (historyIndex <= 0) {
            showStatus(i18n("No previous wallpaper in history."), "info");
            return;
        }
        historyIndex--;
        var entry = history[historyIndex];
        if (!activeWeightedSearch) {
            // With weighted searches that position may belong to another search.
            index = entry.index;
            page = entry.page;
        }
        displayWallpaper(entry.wallpaper, entry.url, true);
    }
    function clearPreloads() {
        preloadImage.source = "";
        preloadImage2.source = "";
        nextPreloadedUrl = "";
    }

    // Off-screen decoders that warm Qt's pixmap path for the next wallpaper(s).
    Image {
        id: preloadImage
        visible: false
        width: 1
        height: 1
        asynchronous: true
        cache: false
        sourceSize: engine.host.wallpaperSourceSize
    }

    Image {
        id: preloadImage2
        visible: false
        width: 1
        height: 1
        asynchronous: true
        cache: false
        sourceSize: engine.host.wallpaperSourceSize
    }

    Timer {
        id: retryTimer
        interval: 60000
        repeat: false
        onTriggered: engine.resumeRetryFetch()
    }

    Timer {
        id: statusHideTimer
        interval: 5000
        repeat: false
        onTriggered: engine.host.statusVisible = false
    }
}
