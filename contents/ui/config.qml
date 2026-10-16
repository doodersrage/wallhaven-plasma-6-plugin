import "../code/wallhaven.js" as Wallhaven
import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.workspace.dbus as PDBus

ColumnLayout {
    // Keep PreviewImage / attribution keys; they are runtime state for the settings preview.

    id: root

    property var wallpaperConfiguration
    // Set by the wallpaper KCM / desktop config dialog; declared so loading does not warn.
    property var configDialog
    property alias formLayout: sourceForm
    readonly property var liveWallpaper: (typeof Plasmoid !== "undefined" && Plasmoid.wallpaperGraphicsObject) ? Plasmoid.wallpaperGraphicsObject : null
    readonly property string previewAttribution: {
        if (wallpaperConfiguration && wallpaperConfiguration.PreviewAttribution)
            return wallpaperConfiguration.PreviewAttribution;

        if (liveWallpaper && liveWallpaper.attributionText)
            return liveWallpaper.attributionText;

        return "";
    }
    readonly property string previewWallpaperId: {
        if (wallpaperConfiguration && wallpaperConfiguration.PreviewWallpaperId)
            return wallpaperConfiguration.PreviewWallpaperId;

        var match = /Wallhaven #([a-z0-9]+)/i.exec(previewAttribution);
        return match ? match[1] : "";
    }
    readonly property string previewThumbUrl: {
        if (previewWallpaperId)
            return Wallhaven.thumbUrlForId(previewWallpaperId);

        if (wallpaperConfiguration && wallpaperConfiguration.PreviewThumbUrl)
            return wallpaperConfiguration.PreviewThumbUrl;

        return "";
    }
    readonly property string previewFileUrl: {
        if (!wallpaperConfiguration)
            return "";

        var value = wallpaperConfiguration.PreviewImage;
        if (!value || value === "null")
            return "";

        return value;
    }
    readonly property string previewWallpaperDetails: {
        if (liveWallpaper && liveWallpaper.wallpaperDetailsText)
            return liveWallpaper.wallpaperDetailsText;

        if (wallpaperConfiguration && wallpaperConfiguration.PreviewWallpaperDetails)
            return wallpaperConfiguration.PreviewWallpaperDetails;

        return "";
    }
    // Key to use for requests made from this dialog: the one typed here, else
    // the one the wallpaper holds (with KWallet it is not in the settings file,
    // so the field above stays empty).
    readonly property string effectiveApiKey: {
        var typed = apiKeyField.text.trim();
        if (typed)
            return typed;

        return liveWallpaper && liveWallpaper.effectiveApiKey ? liveWallpaper.effectiveApiKey : "";
    }
    readonly property real previewWidth: Math.min(420, Math.max(280, width > 0 ? Math.round(width * 0.55) : 360))
    readonly property real previewHeight: Math.round(previewWidth * 9 / 16)
    property alias cfg_SearchText: searchTextField.text
    property alias cfg_ApiKey: apiKeyField.text
    property alias cfg_BrowseMode: browseModeCombo.currentValue
    property alias cfg_CollectionUser: collectionUserField.text
    property alias cfg_CollectionId: collectionIdField.text
    property alias cfg_RandomInterval: intervalSpin.value
    property alias cfg_SlideshowPaused: slideshowPausedCheck.checked
    property alias cfg_IntervalJitterPercent: jitterSpin.value
    property alias cfg_DayIntervalMin: dayIntervalSpin.value
    property alias cfg_NightIntervalMin: nightIntervalSpin.value
    property alias cfg_CrossfadeMs: crossfadeSpin.value
    property alias cfg_TransitionMode: transitionCombo.currentValue
    property alias cfg_ImageQuality: qualityCombo.currentValue
    property alias cfg_FileTypeFilter: fileTypeCombo.currentValue
    property alias cfg_Sortings: sortingsCombo.currentValue
    property alias cfg_LocalSortings: localSortingsCombo.currentValue
    property alias cfg_Order: orderCombo.currentValue
    property alias cfg_CategoryGeneral: generalCheck.checked
    property alias cfg_CategoryAnime: animeCheck.checked
    property alias cfg_CategoryPeople: peopleCheck.checked
    property alias cfg_PuritySfw: sfwCheck.checked
    property alias cfg_PuritySketchy: sketchyCheck.checked
    property alias cfg_PurityNsfw: nsfwCheck.checked
    property alias cfg_MinWidth: minWidthField.text
    property alias cfg_MinHeight: minHeightField.text
    property alias cfg_Ratio: ratioCombo.currentValue
    property alias cfg_ColorFilter: colorCombo.currentValue
    property alias cfg_TopRange: topRangeCombo.currentValue
    property alias cfg_ExactResolutions: resolutionsField.text
    property alias cfg_UseBlacklist: blacklistCheck.checked
    property alias cfg_DedupEnabled: dedupCheck.checked
    property alias cfg_PreferSharpMatches: preferSharpMatchesCheck.checked
    property alias cfg_KenBurnsEnabled: kenBurnsCheck.checked
    property alias cfg_KenBurnsSpeed: kenBurnsSpeedSpin.value
    property alias cfg_ImageEnhanceEnabled: imageEnhanceCheck.checked
    property alias cfg_EnhanceBrightness: enhanceBrightnessSpin.value
    property alias cfg_EnhanceContrast: enhanceContrastSpin.value
    property alias cfg_EnhanceSaturation: enhanceSaturationSpin.value
    property alias cfg_ShowAttribution: attributionCheck.checked
    property alias cfg_AttributionCorner: attributionCornerCombo.currentValue
    property alias cfg_AttributionAutoHideSec: attributionHideSpin.value
    property alias cfg_AttributionFontScale: attributionScaleSpin.value
    property alias cfg_RequestTimeoutSec: requestTimeoutSpin.value
    property alias cfg_RetryDelaySec: retryDelaySpin.value
    property alias cfg_RetryAttempts: retryAttemptsSpin.value
    property alias cfg_NotifyOnRefresh: notifyRefreshCheck.checked
    property alias cfg_NotifyOnError: notifyErrorCheck.checked
    property alias cfg_NotifyWithActions: notifyActionsCheck.checked
    property alias cfg_ShowStatusBanner: statusBannerCheck.checked
    property alias cfg_DiskCacheEnabled: diskCacheCheck.checked
    property alias cfg_DiskCacheMaxSlots: diskCacheSlotsSpin.value
    property alias cfg_DiskCacheMaxMb: diskCacheMaxMbSpin.value
    property alias cfg_CacheWarmCount: cacheWarmCountSpin.value
    property alias cfg_OfflineCacheFallback: offlineCacheCheck.checked
    property alias cfg_OfflineOnlyMode: offlineOnlyCheck.checked
    property alias cfg_OfflinePlaylistPinnedOnly: playlistPinnedCheck.checked
    property alias cfg_MeteredCacheOnly: meteredCacheCheck.checked
    property alias cfg_UpscaleEnabled: upscaleCheck.checked
    property alias cfg_CacheDownloadOriginal: cacheDownloadOriginalCheck.checked
    property alias cfg_PauseOnIdleEnabled: pauseIdleCheck.checked
    property alias cfg_IdlePauseMinutes: idlePauseMinutesSpin.value
    property alias cfg_SyncProfilesEnabled: syncProfilesCheck.checked
    property string cfg_SyncProfilesJson
    property alias cfg_PanelBlurStrength: panelBlurStrengthSpin.value
    property alias cfg_SettingsFilterHint: settingsSearchField.text
    property string cfg_WallpaperHistoryJson
    property string cfg_TagBlocklistJson
    property string cfg_TagFavoritesJson
    property string cfg_CollectionRotationJson
    property string cfg_TimeCapsulesJson
    property string cfg_SearchPresetsJson
    property string cfg_SavedSearchesJson
    property string cfg_SearchHistoryJson
    property alias cfg_UseKWalletForApiKey: kwalletCheck.checked
    property alias cfg_SettingsUiMode: settingsUiModeCombo.currentValue
    property alias cfg_LocalFolderPath: localFolderField.text
    property alias cfg_LocalFolderMaxDepth: localFolderDepthSpin.value
    property alias cfg_LocalFolderExclude: localFolderExcludeField.text
    property string cfg_LocalPlaylistsJson
    property alias cfg_ReducedMotion: reducedMotionCheck.checked
    property alias cfg_ScrubSecretsOnExport: scrubSecretsCheck.checked
    property alias cfg_SmartOfflineEnabled: smartOfflineCheck.checked
    property alias cfg_SmartOfflineDayAware: smartOfflineDayCheck.checked
    property alias cfg_OfflineTagQuery: offlineTagQueryField.text
    property string cfg_TripModeUntilMs
    property string cfg_SettingsUndoJson
    property string cacheBrowserFilter: ""
    property bool cacheBrowserPinnedOnly: false
    property string presetBrowserFilter: ""
    property string collectionSearchQuery: ""
    property string collectionUrlFieldText: ""
    property string savedSearchNameFieldText: ""
    readonly property bool uiSimple: String(cfg_SettingsUiMode || "simple") !== "advanced"
    property alias cfg_ControlBusEnabled: controlBusCheck.checked
    property alias cfg_SyncAdvanceEnabled: syncAdvanceCheck.checked
    property alias cfg_SyncAdvanceGroup: syncGroupField.text
    property alias cfg_VarietyMetadataEnabled: varietyCheck.checked
    property alias cfg_TimeOfDayEnabled: timeOfDayCheck.checked
    property alias cfg_DaySearch: daySearchField.text
    property alias cfg_NightSearch: nightSearchField.text
    property alias cfg_ScheduleEnabled: scheduleCheck.checked
    property alias cfg_WeekdaySearch: weekdaySearchField.text
    property alias cfg_WeekendSearch: weekendSearchField.text
    property alias cfg_CollectionRotationEnabled: collectionRotationCheck.checked
    property alias cfg_SyncLockScreen: lockScreenCheck.checked
    property alias cfg_PanelTintEnabled: panelTintCheck.checked
    property alias cfg_ParallaxEnabled: parallaxCheck.checked
    property alias cfg_ParallaxStrength: parallaxStrengthSpin.value
    property alias cfg_VarietyFolderPath: varietyFolderField.text
    property alias cfg_VarietySymlinkEnabled: varietySymlinkCheck.checked
    property alias cfg_VarietyWatchEnabled: varietyWatchCheck.checked
    property alias cfg_SetupWizardCompleted: setupWizardCompletedFlag.value
    property alias cfg_WallpaperOfDayEnabled: wallpaperOfDayCheck.checked
    property alias cfg_FavoritesRefreshMin: favoritesRefreshSpin.value
    property alias cfg_DebugLogEnabled: debugLogCheck.checked
    property alias cfg_AdaptivePreloadEnabled: adaptivePreloadCheck.checked
    property alias cfg_PreloadCount: preloadCountSpin.value
    property alias cfg_AutoPanelAccentEnabled: autoPanelAccentCheck.checked
    property alias cfg_PauseOnBatteryLow: pauseBatteryCheck.checked
    property alias cfg_BatteryLowThreshold: batteryThresholdSpin.value
    property alias cfg_PauseWhenInactive: pauseInactiveCheck.checked
    property alias cfg_SmartColorFromWallpaper: smartColorCheck.checked
    property alias cfg_MusicReactiveEnabled: musicReactiveCheck.checked
    property alias cfg_MusicReactiveIntensity: musicReactiveIntensitySpin.value
    property alias cfg_WeatherReactiveEnabled: weatherReactiveCheck.checked
    property alias cfg_WeatherLocation: weatherLocationField.text
    property alias cfg_AchievementsEnabled: achievementsCheck.checked
    property alias cfg_SystemThemeSyncEnabled: systemThemeSyncCheck.checked
    property string settingsFilter: ""
    // Categories/purity/resolution filters only apply to Search browse mode.
    readonly property bool searchFilters: !root.uiSimple && browseModeCombo.currentValue === "search"
    readonly property var settingsFilterKeywords: [
        "search", "filter", "settings", "source", "tags", "query", "cache", "variety",
        "dbus", "slideshow", "blocklist", "preset", "history", "sync", "shortcut",
        "debug", "import", "export", "favorites", "collection", "interval", "transition",
        "attribution", "ken", "parallax", "panel", "battery", "offline", "kwallet",
        "toplist", "wotd", "refresh", "playback", "advanced", "similar", "quality",
        "music", "weather", "achievement", "streak", "milestone", "theme", "capsule",
        "swipe", "like", "dislike", "idle", "upscaler", "original", "blur", "profile",
        "laptop", "metered", "seen", "duplicate", "info", "bug", "github", "http",
        "playlist", "pinned", "health", "rate", "limit", "kwallet", "wallet", "secret",
        "details", "collection", "url", "simple", "advanced", "local", "folder", "motion",
        "accessibility", "scrub", "schema", "depth", "exclude", "day", "night", "gallery",
        "compact", "pin", "unpin", "playlist", "tag", "desktop", "profile", "filter",
    ]

    function rowVisible(keywords) {
        return fieldVisible(keywords);
    }

    function advancedVisible(keywords) {
        return !root.uiSimple && rowVisible(keywords);
    }


    property bool showSetupWizard: wallpaperConfiguration && !wallpaperConfiguration.SetupWizardCompleted
    property bool dbusPollCompleted: false
    property bool dbusPolledOnline: false
    property bool upscalerPollCompleted: false
    property string upscalerPolledPath: ""
    readonly property bool dbusServiceOnline: dbusPolledOnline
        || !!(liveWallpaper && liveWallpaper.dbusServiceAvailable)
    readonly property bool upscalerStatusKnown: upscalerPollCompleted
        || !!(liveWallpaper && liveWallpaper.upscalerStatusKnown)
    readonly property bool upscalerAvailable: (upscalerPollCompleted && upscalerPolledPath !== "")
        || !!(liveWallpaper && liveWallpaper.upscalerAvailable)
    property string varietyPreviewSearch: ""

    function fieldVisible(keywords) {
        if (!settingsFilter || !keywords || !keywords.length)
            return true;

        var needle = settingsFilter.toLowerCase();
        for (var i = 0; i < keywords.length; i++) {
            if (String(keywords[i]).toLowerCase().indexOf(needle) >= 0)
                return true;

        }
        return false;
    }

    function settingsFilterMatchesAny() {
        if (!settingsFilter)
            return true;

        var needle = settingsFilter.toLowerCase();
        for (var i = 0; i < settingsFilterKeywords.length; i++) {
            if (String(settingsFilterKeywords[i]).toLowerCase().indexOf(needle) >= 0)
                return true;
        }
        return false;
    }

    function importBundledPresets(presets, emptyMessage, successMessage) {
        if (!presets || !presets.length) {
            importExportStatus.text = emptyMessage;
            return;
        }

        var merged = Wallhaven.mergePresetLists(currentPresets(), presets);
        persistPresets(merged);
        if (presets[0] && presets[0].name) {
            for (var i = 0; i < merged.length; i++) {
                if (merged[i].name === presets[0].name) {
                    presetCombo.currentIndex = i;
                    break;
                }
            }
        }
        importExportStatus.text = successMessage;
    }

    function importCuratedPresets() {
        var curated = Wallhaven.bundledCuratedPresets();
        importBundledPresets(curated, i18n("Could not load curated presets."),
            i18n("Imported %1 curated preset(s).", curated.length));
    }

    function importCommunityPresets() {
        var community = Wallhaven.bundledCommunityPresets();
        importBundledPresets(community, i18n("Could not load community presets."),
            i18n("Imported %1 community preset(s).", community.length));
    }

    function importPresetFromUrlField() {
        if (!presetUrlField.text.trim())
            return ;

        if (liveWallpaper && liveWallpaper.importPresetFromUrl) {
            liveWallpaper.importPresetFromUrl(presetUrlField.text.trim());
            importExportStatus.text = i18n("Sent preset import request.");
        }
    }

    function resetSetupWizard() {
        if (!wallpaperConfiguration)
            return ;

        wallpaperConfiguration.SetupWizardCompleted = false;
        if (wallpaperConfiguration.writeConfig)
            wallpaperConfiguration.writeConfig();

        setupWizardCompletedFlag.value = false;
    }

    function shareSelectedPresetUrl() {
        var presets = currentPresets();
        if (presetCombo.currentIndex < 0 || presetCombo.currentIndex >= presets.length)
            return ;

        var url = Wallhaven.buildPresetShareUrl(presets[presetCombo.currentIndex]);
        settingsClipboardHelper.text = url;
        settingsClipboardHelper.selectAll();
        settingsClipboardHelper.copy();
        importExportStatus.text = i18n("Preset share URL copied.");
    }

    function finishSetupWizard() {
        if (!wallpaperConfiguration)
            return ;

        wallpaperConfiguration.SetupWizardCompleted = true;
        if (wallpaperConfiguration.writeConfig)
            wallpaperConfiguration.writeConfig();

        setupWizardCompletedFlag.value = true;
    }

    function refreshCacheModel() {
        cacheModel.clear();
        if (!liveWallpaper || !liveWallpaper.getCacheEntries)
            return ;

        var entries = Wallhaven.filterCacheEntries(
            liveWallpaper.getCacheEntries(),
            root.cacheBrowserFilter,
            root.cacheBrowserPinnedOnly,
        );
        for (var i = 0; i < entries.length; i++) {
            cacheModel.append(entries[i]);
        }
    }

    function tagBlocklistText() {
        return Wallhaven.parseTagBlocklist(cfg_TagBlocklistJson || "[]").join(", ");
    }

    function persistTagBlocklist(text) {
        var tags = String(text || "").split(",").map(function(tag) {
            return tag.trim();
        }).filter(function(tag) {
            return tag.length > 0;
        });
        cfg_TagBlocklistJson = Wallhaven.serializeTagBlocklist(tags);
    }

    function collectionRotationText() {
        return Wallhaven.formatCollectionRotationLines(Wallhaven.parseCollectionRotation(cfg_CollectionRotationJson || "[]"));
    }

    function persistCollectionRotation(text) {
        var entries = Wallhaven.parseCollectionRotationLines(text);
        cfg_CollectionRotationJson = Wallhaven.serializeCollectionRotation(entries);
    }

    function timeCapsuleText() {
        return Wallhaven.formatTimeCapsuleLines(Wallhaven.parseTimeCapsules(cfg_TimeCapsulesJson || "[]"));
    }

    function persistTimeCapsules(text) {
        var entries = Wallhaven.parseTimeCapsuleLines(text);
        cfg_TimeCapsulesJson = Wallhaven.serializeTimeCapsules(entries);
    }

    function favoriteTagsText() {
        return Wallhaven.parseTagFavorites(cfg_TagFavoritesJson || "[]").join(", ");
    }

    function persistFavoriteTags(text) {
        var tags = String(text || "").split(",").map(function(t) {
            return t.trim();
        }).filter(function(t) {
            return t;
        });
        cfg_TagFavoritesJson = Wallhaven.serializeTagBlocklist(tags);
    }

    function currentHistoryEntries() {
        if (liveWallpaper && liveWallpaper.wallpaperHistoryEntries && liveWallpaper.wallpaperHistoryEntries.length)
            return liveWallpaper.wallpaperHistoryEntries;

        if (liveWallpaper && liveWallpaper.getWallpaperHistory) {
            var live = liveWallpaper.getWallpaperHistory();
            if (live && live.length)
                return live;

        }
        var raw = cfg_WallpaperHistoryJson || "";
        if (!raw && wallpaperConfiguration)
            raw = wallpaperConfiguration.WallpaperHistoryJson || "";

        return Wallhaven.parseWallpaperHistory(raw || "[]");
    }

    function refreshHistoryModel() {
        var entries = currentHistoryEntries();
        historyModel.clear();
        for (var i = entries.length - 1; i >= 0; i--) {
            historyModel.append({
                id: String(entries[i].id || ""),
                thumbUrl: String(entries[i].thumbUrl || Wallhaven.thumbUrlForId(entries[i].id)),
                ts: Number(entries[i].ts) || 0,
            });
        }
    }

    function saveConfig() {
    }

    function currentPresets() {
        return Wallhaven.parseSearchPresets(cfg_SearchPresetsJson || "[]");
    }

    function setComboValue(combo, value) {
        if (!combo || value === undefined || value === null)
            return;

        var model = combo.model;
        if (!model)
            return;

        for (var i = 0; i < model.length; i++) {
            if (model[i] && model[i].value === value) {
                combo.currentIndex = i;
                return;
            }
        }
    }

    function applySearchPreset(preset) {
        if (!preset || !wallpaperConfiguration)
            return;

        var normalized = Wallhaven.normalizeSearchPreset(preset);
        Wallhaven.applyPresetToConfig(preset, wallpaperConfiguration);
        if (normalized.SearchText !== undefined)
            searchTextField.text = normalized.SearchText;

        root.setComboValue(sortingsCombo, normalized.Sortings);
        root.setComboValue(orderCombo, normalized.Order);
        root.setComboValue(topRangeCombo, normalized.TopRange);
        root.setComboValue(ratioCombo, normalized.Ratio);
        root.setComboValue(colorCombo, normalized.ColorFilter);
        if (normalized.CategoryGeneral !== undefined)
            generalCheck.checked = normalized.CategoryGeneral;

        if (normalized.CategoryAnime !== undefined)
            animeCheck.checked = normalized.CategoryAnime;

        if (normalized.CategoryPeople !== undefined)
            peopleCheck.checked = normalized.CategoryPeople;

        if (normalized.PuritySfw !== undefined)
            sfwCheck.checked = normalized.PuritySfw;

        if (normalized.PuritySketchy !== undefined)
            sketchyCheck.checked = normalized.PuritySketchy;

        if (normalized.PurityNsfw !== undefined)
            nsfwCheck.checked = normalized.PurityNsfw;

        if (normalized.MinWidth !== undefined)
            minWidthField.text = normalized.MinWidth;

        if (normalized.MinHeight !== undefined)
            minHeightField.text = normalized.MinHeight;

        if (normalized.ExactResolutions !== undefined)
            resolutionsField.text = normalized.ExactResolutions;

        if (normalized.UseBlacklist !== undefined)
            blacklistCheck.checked = normalized.UseBlacklist;

        if (normalized.TimeOfDayEnabled !== undefined)
            timeOfDayCheck.checked = normalized.TimeOfDayEnabled;

        if (normalized.DaySearch !== undefined)
            daySearchField.text = normalized.DaySearch;

        if (normalized.NightSearch !== undefined)
            nightSearchField.text = normalized.NightSearch;

        if (wallpaperConfiguration.writeConfig)
            wallpaperConfiguration.writeConfig();

        if (liveWallpaper && liveWallpaper.reloadWallpaper)
            liveWallpaper.reloadWallpaper();

    }

    function currentLocalPlaylists() {
        return Wallhaven.parseLocalPlaylists(cfg_LocalPlaylistsJson || "[]");
    }

    function persistLocalPlaylists(entries) {
        cfg_LocalPlaylistsJson = Wallhaven.serializeLocalPlaylists(entries || []);
    }

    function saveCurrentLocalPlaylist() {
        var name = localPlaylistNameField.text.trim();
        var folder = localFolderField.text.trim();
        if (!name || !folder) {
            importExportStatus.text = i18n("Name and folder path are required to save a local playlist.");
            return;
        }
        var entries = currentLocalPlaylists().slice();
        var playlist = {
            name: name,
            path: folder,
            maxDepth: localFolderDepthSpin.value,
            exclude: localFolderExcludeField.text,
            sortings: localSortingsCombo.currentValue || "ascending",
        };
        var replaced = false;
        for (var i = 0; i < entries.length; i++) {
            if (entries[i].name === name) {
                entries[i] = playlist;
                replaced = true;
                break;
            }
        }
        if (!replaced)
            entries.push(playlist);
        persistLocalPlaylists(entries);
        importExportStatus.text = i18n("Saved local playlist \"%1\".", name);
    }

    function persistPresets(presets) {
        cfg_SearchPresetsJson = Wallhaven.serializeSearchPresets(presets || []);
        presetCombo.model = presets || [];
    }

    function buildCurrentConfigObject() {
        return Wallhaven.buildPresetSnapshotFromCfg({
            SearchText: cfg_SearchText,
            BrowseMode: cfg_BrowseMode,
            CollectionUser: cfg_CollectionUser,
            CollectionId: cfg_CollectionId,
            Sortings: cfg_Sortings,
            LocalSortings: cfg_LocalSortings,
            Order: cfg_Order,
            TopRange: cfg_TopRange,
            CategoryGeneral: cfg_CategoryGeneral,
            CategoryAnime: cfg_CategoryAnime,
            CategoryPeople: cfg_CategoryPeople,
            PuritySfw: cfg_PuritySfw,
            PuritySketchy: cfg_PuritySketchy,
            PurityNsfw: cfg_PurityNsfw,
            MinWidth: cfg_MinWidth,
            MinHeight: cfg_MinHeight,
            Ratio: cfg_Ratio,
            ColorFilter: cfg_ColorFilter,
            ExactResolutions: cfg_ExactResolutions,
            UseBlacklist: cfg_UseBlacklist,
            DedupEnabled: cfg_DedupEnabled,
            PreferSharpMatches: cfg_PreferSharpMatches,
            FileTypeFilter: cfg_FileTypeFilter,
            TagBlocklistJson: cfg_TagBlocklistJson,
            TagFavoritesJson: cfg_TagFavoritesJson,
            TimeOfDayEnabled: cfg_TimeOfDayEnabled,
            DaySearch: cfg_DaySearch,
            NightSearch: cfg_NightSearch,
            ScheduleEnabled: cfg_ScheduleEnabled,
            WeekdaySearch: cfg_WeekdaySearch,
            WeekendSearch: cfg_WeekendSearch,
            WallpaperOfDayEnabled: cfg_WallpaperOfDayEnabled,
        });
    }

    function exportSettingsToClipboard() {
        if (!wallpaperConfiguration)
            return ;

        var json = Wallhaven.exportSettingsSnapshot(wallpaperConfiguration);
        settingsClipboardHelper.text = json;
        settingsClipboardHelper.selectAll();
        settingsClipboardHelper.copy();
        importExportStatus.text = i18n("Settings copied to clipboard as JSON.");
    }

    function importSettingsFromText(raw) {
        if (!wallpaperConfiguration)
            return ;

        try {
            var settings = Wallhaven.importSettingsSnapshot(raw);
            var keys = Object.keys(settings);
            for (var i = 0; i < keys.length; i++) {
                wallpaperConfiguration[keys[i]] = settings[keys[i]];
            }
            if (wallpaperConfiguration.writeConfig)
                wallpaperConfiguration.writeConfig();

            if (liveWallpaper && liveWallpaper.reloadWallpaper)
                liveWallpaper.reloadWallpaper();

            importExportStatus.text = i18n("Settings imported.");
        } catch (e) {
            importExportStatus.text = i18n("Could not import settings file.");
        }
    }

    Layout.fillWidth: true
    implicitHeight: Math.max(previewColumn.implicitHeight + settingsModeRow.implicitHeight + (root.uiSimple ? essentialsForm.implicitHeight : tabBar.implicitHeight + tabs.implicitHeight) + (setupWizardPanel.visible ? setupWizardPanel.implicitHeight : 0) + Kirigami.Units.gridUnit * 2, 420)
    spacing: Kirigami.Units.smallSpacing
    Component.onCompleted: {
        refreshHistoryModel();
        refreshCacheModel();
    }

    QtObject {
        id: setupWizardCompletedFlag

        property bool value: wallpaperConfiguration ? wallpaperConfiguration.SetupWizardCompleted : true
    }

    ListModel {
        id: cacheModel
    }

    ListModel {
        id: historyModel
    }

    TextEdit {
        id: settingsClipboardHelper

        visible: false
        width: 1
        height: 1
    }

    QtControls2.Label {
        id: importExportStatus

        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        opacity: 0.7
        visible: text !== ""
    }

    Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.refreshHistoryModel();
            // The running wallpaper already tracks the helper and the upscaler
            // (dbusServiceOnline / upscaler* read it); only ask ourselves when
            // Wallhaven is not the active wallpaper yet.
            if (liveWallpaper) {
                root.dbusPolledOnline = false;
                root.upscalerPollCompleted = false;
                root.dbusPollCompleted = true;
                return;
            }
            if (typeof PDBus === "undefined" || !PDBus.SessionBus) {
                root.dbusPollCompleted = true;
                root.dbusPolledOnline = !!(liveWallpaper && liveWallpaper.dbusServiceAvailable);
                return;
            }
            var msg = new PDBus.dbusMessage({
                service: "org.robertsm.Wallhaven",
                path: "/Wallhaven",
                iface: "org.robertsm.Wallhaven",
                member: "Ping",
                signature: "",
                arguments: [],
            });
            PDBus.SessionBus.asyncCall(msg, function() {
                root.dbusPolledOnline = true;
                root.dbusPollCompleted = true;
                var upscaleMsg = new PDBus.dbusMessage({
                    service: "org.robertsm.Wallhaven",
                    path: "/Wallhaven",
                    iface: "org.robertsm.Wallhaven",
                    member: "UpscalerAvailable",
                    signature: "",
                    arguments: [],
                });
                PDBus.SessionBus.asyncCall(upscaleMsg, function(reply) {
                    root.upscalerPolledPath = Wallhaven.dbusReplyAsString(reply);
                    root.upscalerPollCompleted = true;
                }, function() {
                    root.upscalerPolledPath = "";
                    root.upscalerPollCompleted = true;
                });
            }, function() {
                root.dbusPolledOnline = false;
                root.dbusPollCompleted = true;
                root.upscalerPolledPath = "";
                root.upscalerPollCompleted = true;
            });
        }
    }

    Kirigami.InlineMessage {
        Layout.fillWidth: true
        visible: root.dbusPollCompleted && !root.dbusServiceOnline
        type: Kirigami.MessageType.Warning
        text: i18n("Wallhaven D-Bus service is not running. Run: systemctl --user enable --now wallhaven-dbus.service")
    }

    ColumnLayout {
        id: setupWizardPanel

        Layout.fillWidth: true
        visible: root.showSetupWizard
        spacing: Kirigami.Units.smallSpacing

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            type: Kirigami.MessageType.Information
            text: i18n("Welcome to Wallhaven for Plasma")
        }

        Kirigami.FormLayout {
            Layout.fillWidth: true
            twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

            QtControls2.Label {
                Kirigami.FormData.label: i18n("Getting started:")
                    visible: rowVisible(["getting", "started"])
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: i18n("Optional API key for NSFW/favorites. Later: try Offline playlist or local folder playlists (All settings → Wallpapers) and smart offline (All settings → Storage).")
            }

            QtControls2.TextField {
                id: wizardApiKeyField

                Kirigami.FormData.label: i18n("API key:")
                    visible: rowVisible(["api", "key"])
                Layout.fillWidth: true
                placeholderText: i18n("API key (optional)")
                echoMode: TextInput.Password
                text: apiKeyField.text
                onTextEdited: apiKeyField.text = text
            }

            QtControls2.TextField {
                id: wizardSearchField

                Kirigami.FormData.label: i18n("Search:")
                    visible: rowVisible(["search"])
                Layout.fillWidth: true
                placeholderText: i18n("Search tags, e.g. nature landscape")
                text: searchTextField.text
                onTextEdited: searchTextField.text = text
            }

            QtControls2.SpinBox {
                id: wizardIntervalSpin

                Kirigami.FormData.label: i18n("Slideshow interval (min):")
                    visible: rowVisible(["slideshow", "interval", "min"])
                from: 0
                to: intervalSpin.to
                // Mirror only; write back on user edits. The old 30-min fallback and
                // 240 cap rewrote the real interval just by opening settings.
                value: intervalSpin.value
                onValueModified: intervalSpin.value = value
            }

            QtControls2.Button {
                Kirigami.FormData.label: i18n("Presets:")
                    visible: rowVisible(["presets"])
                text: i18n("Import curated presets")
                onClicked: root.importCuratedPresets()
            }

            QtControls2.Label {
                Kirigami.FormData.label: i18n("Setup status:")
                    visible: rowVisible(["setup", "status"])
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.85
                text: root.dbusServiceOnline
                    ? i18n("D-Bus service: online")
                    : i18n("D-Bus service: offline — run: systemctl --user enable --now wallhaven-dbus.service")
            }

            QtControls2.Label {
                Kirigami.FormData.label: " "
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.85
                text: {
                    if (!root.upscalerStatusKnown)
                        return i18n("Upscaler: checking…");
                    return root.upscalerAvailable
                        ? i18n("Upscaler: realesrgan-ncnn-vulkan found")
                        : i18n("Upscaler: not installed (optional)");
                }
            }

            QtControls2.Label {
                Kirigami.FormData.label: " "
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                opacity: 0.7
                text: i18n("Shortcuts: ./dev-helper.sh install-shortcuts (Meta+Ctrl+Alt+arrows)")
            }

            RowLayout {
                Kirigami.FormData.label: " "

                Item {
                    Layout.fillWidth: true
                }

                QtControls2.Button {
                    text: i18n("Skip")
                    onClicked: root.finishSetupWizard()
                }

                QtControls2.Button {
                    text: i18n("Finish")
                    onClicked: {
                        if (wallpaperConfiguration) {
                            wallpaperConfiguration.RandomInterval = Math.max(wallpaperConfiguration.RandomInterval, wizardIntervalSpin.value);
                            if (wizardSearchField.text.trim()) {
                                wallpaperConfiguration.SearchText = wizardSearchField.text.trim();
                                wallpaperConfiguration.BrowseMode = "search";
                            }
                            if (wallpaperConfiguration.writeConfig)
                                wallpaperConfiguration.writeConfig();

                        }
                        root.finishSetupWizard();
                    }
                }

            }

        }

    }

    // Current wallpaper: landscape preview above description, centered
    ColumnLayout {
        id: previewColumn

        Layout.fillWidth: true
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: Kirigami.Units.smallSpacing
        Layout.bottomMargin: Kirigami.Units.smallSpacing
        Layout.maximumWidth: Math.min(root.previewWidth + Kirigami.Units.largeSpacing * 2, root.width)
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Heading {
            text: i18n("Current Wallpaper")
            level: 3
            Layout.alignment: Qt.AlignHCenter
        }

        Rectangle {
            id: previewFrame

            Layout.preferredWidth: root.previewWidth
            Layout.preferredHeight: root.previewHeight
            Layout.alignment: Qt.AlignHCenter
            color: Kirigami.Theme.backgroundColor
            border.color: Kirigami.Theme.disabledTextColor
            border.width: 1
            radius: Kirigami.Units.smallSpacing
            clip: true

            // Prefer Wallhaven thumb; cache is a screen-grab fallback.
            Image {
                id: thumbPreviewImage

                anchors.fill: parent
                anchors.margins: 1
                fillMode: Image.PreserveAspectCrop
                source: root.previewThumbUrl
                asynchronous: true
                cache: false
                visible: status === Image.Ready
            }

            Image {
                id: filePreviewImage

                anchors.fill: parent
                anchors.margins: 1
                fillMode: Image.PreserveAspectCrop
                source: root.previewFileUrl
                asynchronous: true
                cache: false
                visible: !thumbPreviewImage.visible && status === Image.Ready
            }

            Kirigami.Icon {
                anchors.centerIn: parent
                width: Kirigami.Units.iconSizes.large
                height: width
                source: (root.previewFileUrl || root.previewThumbUrl) ? "image-loading" : "image-x-generic"
                visible: !thumbPreviewImage.visible && !filePreviewImage.visible
            }

        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: root.previewWidth
            Layout.alignment: Qt.AlignHCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.previewAttribution !== "" ? root.previewAttribution : i18n("No wallpaper loaded yet. Apply Wallhaven as the wallpaper type and wait for the first image.")
            opacity: root.previewAttribution !== "" ? 1 : 0.7
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: root.previewWidth
            Layout.alignment: Qt.AlignHCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            opacity: 0.85
            visible: root.previewWallpaperDetails !== ""
            text: root.previewWallpaperDetails
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.maximumWidth: root.previewWidth
            Layout.alignment: Qt.AlignHCenter
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            opacity: 0.7
            text: i18n("Wallpaper Actions: Reload / Next / Similar / Pause / Copy / Block / Save.")
        }

    }

    QtObject {
        id: apiKeyValidator

        property bool checking: false
        property string statusText: ""

        function validate() {
            statusText = "";
            if (!root.effectiveApiKey) {
                statusText = i18n("Enter an API key first.");
                return ;
            }
            checking = true;
            var xhr = new XMLHttpRequest();
            xhr.open("GET", Wallhaven.buildSettingsUrl(root.effectiveApiKey));
            xhr.timeout = 15000;
            xhr.onreadystatechange = function() {
                if (xhr.readyState !== XMLHttpRequest.DONE)
                    return ;

                checking = false;
                if (xhr.status === 200) {
                    statusText = i18n("API key is valid.");
                    if (wallpaperConfiguration)
                        wallpaperConfiguration.ApiKeyValid = true;

                } else {
                    statusText = i18n("API key validation failed (%1).", xhr.status);
                    if (wallpaperConfiguration)
                        wallpaperConfiguration.ApiKeyValid = false;

                }
            };
            xhr.onerror = function() {
                checking = false;
                statusText = i18n("Network error while validating API key.");
            };
            xhr.send();
        }

    }

    QtObject {
        id: searchValidator

        property bool checking: false
        property string statusText: ""

        function testSearch() {
            statusText = "";
            checking = true;
            var cfg = root.buildCurrentConfigObject();
            cfg.FileTypeFilter = fileTypeCombo.currentValue;
            cfg.ApiKey = root.effectiveApiKey;
            cfg.Sortings = sortingsCombo.currentValue;
            cfg.Order = orderCombo.currentValue;
            cfg.TopRange = topRangeCombo.currentValue;
            var state = {
                "page": 1,
                "seed": "test",
                "searchQuery": searchTextField.text,
                "screenWidth": 1920,
                "screenHeight": 1080
            };
            var xhr = new XMLHttpRequest();
            xhr.open("GET", Wallhaven.buildSearchUrl(cfg, state));
            xhr.timeout = 20000;
            xhr.onreadystatechange = function() {
                if (xhr.readyState !== XMLHttpRequest.DONE)
                    return ;

                checking = false;
                if (xhr.status !== 200) {
                    statusText = i18n("Search test failed (%1).", xhr.status);
                    return ;
                }
                try {
                    var json = JSON.parse(xhr.responseText);
                    var total = json.meta && json.meta.total !== undefined ? json.meta.total : 0;
                    statusText = i18n("Search test: %1 result(s).", total);
                } catch (e) {
                    statusText = i18n("Could not parse search response.");
                }
            };
            xhr.onerror = function() {
                checking = false;
                statusText = i18n("Network error during search test.");
            };
            xhr.send();
        }

    }

    QtObject {
        id: collectionsLoader

        property var entries: []
        property var allEntries: []
        property bool loading: false
        property string errorText: ""

        function refresh() {
            errorText = "";
            entries = [];
            allEntries = [];
            var user = collectionUserField.text.trim();
            var url = "";
            if (user) {
                url = Wallhaven.buildCollectionsUrlForUser(user, root.effectiveApiKey);
            } else if (root.effectiveApiKey) {
                url = Wallhaven.buildCollectionsUrl(root.effectiveApiKey);
            } else {
                errorText = i18n("Enter an API key or a collection username first.");
                return;
            }
            loading = true;
            var xhr = new XMLHttpRequest();
            xhr.open("GET", url);
            xhr.setRequestHeader("Accept", "application/json");
            xhr.timeout = 30000;
            xhr.onreadystatechange = function() {
                if (xhr.readyState !== XMLHttpRequest.DONE)
                    return ;

                loading = false;
                if (xhr.status === 200) {
                    try {
                        allEntries = Wallhaven.parseCollectionsResponse(JSON.parse(xhr.responseText));
                        applyFilter();
                        if (!allEntries.length)
                            errorText = i18n("No collections found.");
                        else
                            syncPickerSelection();
                    } catch (e) {
                        errorText = i18n("Could not parse collections response.");
                    }
                } else {
                    errorText = i18n("Failed to load collections (%1).", xhr.status);
                }
            };
            xhr.onerror = function() {
                loading = false;
                errorText = i18n("Network error while loading collections.");
            };
            xhr.ontimeout = function() {
                loading = false;
                errorText = i18n("Timed out while loading collections.");
            };
            xhr.send();
        }

        function applyFilter() {
            entries = Wallhaven.filterCollectionsByQuery(allEntries, root.collectionSearchQuery);
            if (allEntries.length && !entries.length)
                errorText = i18n("No collections match “%1”.", root.collectionSearchQuery);
            else if (entries.length)
                errorText = "";
        }

        function applySelection(index) {
            if (index < 0 || index >= entries.length)
                return ;

            var entry = entries[index];
            collectionUserField.text = entry.username;
            collectionIdField.text = entry.id;
        }

        function applyShareUrl(raw) {
            var parsed = Wallhaven.parseCollectionShareUrl(raw);
            if (!parsed) {
                errorText = i18n("Could not parse collection URL. Use https://wallhaven.cc/collections/user/id");
                return;
            }
            collectionUserField.text = parsed.username;
            collectionIdField.text = parsed.id;
            errorText = "";
            refresh();
        }

        function syncPickerSelection() {
            for (var i = 0; i < entries.length; i++) {
                if (entries[i].id === collectionIdField.text && entries[i].username === collectionUserField.text) {
                    collectionPickerCombo.currentIndex = i;
                    return ;
                }
            }
        }

    }

    // Essentials ↔ All settings, plus the settings filter (All settings only).
    RowLayout {
        id: settingsModeRow

        Layout.fillWidth: true
        spacing: Kirigami.Units.smallSpacing

        QtControls2.Label {
            text: i18n("Show:")
        }

        QtControls2.ComboBox {
            id: settingsUiModeCombo

            textRole: "label"
            valueRole: "value"
            model: [{
                "label": i18n("Essentials"),
                "value": "simple"
            }, {
                "label": i18n("All settings"),
                "value": "advanced"
            }]
        }

        QtControls2.TextField {
            id: settingsSearchField

            Layout.fillWidth: true
            visible: !root.uiSimple
            placeholderText: i18n("Filter settings…")
            onTextChanged: root.settingsFilter = text.trim()
        }

        Item {
            Layout.fillWidth: true
            visible: root.uiSimple
        }

    }

    QtControls2.Label {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        opacity: 0.65
        visible: !root.uiSimple && root.settingsFilter !== "" && !root.settingsFilterMatchesAny()
        text: i18n("No settings match %1. Try another tab or clear the filter.", root.settingsFilter)
    }

    // Essentials: the handful of options most people change. Every control mirrors
    // the real one in All settings (which owns the cfg_ alias) and writes back only
    // on user edits, so switching views never changes a setting by itself.
    Kirigami.FormLayout {
        id: essentialsForm

        Layout.fillWidth: true
        visible: root.uiSimple
        twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

        QtControls2.ComboBox {
            Kirigami.FormData.label: i18n("Wallpapers from:")
            textRole: "label"
            valueRole: "value"
            model: browseModeCombo.model
            currentIndex: browseModeCombo.currentIndex
            onActivated: function(index) {
                browseModeCombo.currentIndex = index;
            }
        }

        QtControls2.TextField {
            Kirigami.FormData.label: i18n("Search:")
            Layout.fillWidth: true
            visible: browseModeCombo.currentValue === "search"
            placeholderText: i18n("Search tags, e.g. nature landscape")
            text: searchTextField.text
            onTextEdited: searchTextField.text = text
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            visible: browseModeCombo.currentValue !== "search"
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Set up this source under All settings → Wallpapers.")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Categories:")
            visible: browseModeCombo.currentValue === "search"

            QtControls2.CheckBox {
                text: i18n("General")
                checked: generalCheck.checked
                onToggled: generalCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("Anime")
                checked: animeCheck.checked
                onToggled: animeCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("People")
                checked: peopleCheck.checked
                onToggled: peopleCheck.checked = checked
            }

        }

        RowLayout {
            Kirigami.FormData.label: i18n("Purity:")
            visible: browseModeCombo.currentValue === "search"

            QtControls2.CheckBox {
                text: i18n("SFW")
                checked: sfwCheck.checked
                onToggled: sfwCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("Sketchy")
                checked: sketchyCheck.checked
                onToggled: sketchyCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("NSFW")
                checked: nsfwCheck.checked
                onToggled: nsfwCheck.checked = checked
            }

        }

        RowLayout {
            Kirigami.FormData.label: i18n("Change every:")

            QtControls2.SpinBox {
                from: intervalSpin.from
                to: intervalSpin.to
                value: intervalSpin.value
                onValueModified: intervalSpin.value = value
            }

            QtControls2.Label {
                text: i18n("minutes (0 = manual only)")
            }

        }

        QtControls2.CheckBox {
            Kirigami.FormData.label: i18n("Slideshow:")
            text: i18n("Paused")
            checked: slideshowPausedCheck.checked
            onToggled: slideshowPausedCheck.checked = checked
        }

        QtControls2.ComboBox {
            Kirigami.FormData.label: i18n("Transition:")
            textRole: "label"
            model: transitionCombo.model
            currentIndex: transitionCombo.currentIndex
            onActivated: function(index) {
                transitionCombo.currentIndex = index;
            }
        }

        // Ken Burns and parallax move the image all the time; keep them in sight
        // here so a zooming wallpaper can be traced back to its setting.
        ColumnLayout {
            Kirigami.FormData.label: i18n("Motion:")
            spacing: 0

            QtControls2.CheckBox {
                text: i18n("Slow pan/zoom")
                enabled: !reducedMotionCheck.checked
                checked: kenBurnsCheck.checked
                onToggled: kenBurnsCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("Slowly pan across the wallpaper")
                enabled: !reducedMotionCheck.checked
                checked: parallaxCheck.checked
                onToggled: parallaxCheck.checked = checked
            }

            QtControls2.Label {
                Layout.fillWidth: true
                visible: reducedMotionCheck.checked
                wrapMode: Text.WordWrap
                opacity: 0.7
                text: i18n("Reduced motion is on, so neither effect runs.")
            }
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Pause when:")
            spacing: 0

            QtControls2.CheckBox {
                text: i18n("Screen is locked")
                checked: pauseInactiveCheck.checked
                onToggled: pauseInactiveCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("Session is idle")
                checked: pauseIdleCheck.checked
                onToggled: pauseIdleCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("Battery is low")
                checked: pauseBatteryCheck.checked
                onToggled: pauseBatteryCheck.checked = checked
            }

        }

        QtControls2.CheckBox {
            Kirigami.FormData.label: i18n("Lock screen:")
            text: i18n("Use the current wallpaper")
            checked: lockScreenCheck.checked
            onToggled: lockScreenCheck.checked = checked
        }

        QtControls2.TextField {
            Kirigami.FormData.label: i18n("API key:")
            Layout.fillWidth: true
            echoMode: TextInput.Password
            placeholderText: i18n("Optional — needed for NSFW and favorites")
            text: apiKeyField.text
            onTextEdited: apiKeyField.text = text
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            icon.name: "configure"
            text: i18n("Show all settings…")
            onClicked: settingsUiModeCombo.currentIndex = 1
        }

    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: tabBar.implicitHeight
        visible: !root.uiSimple

        QtControls2.TabBar {
            id: tabBar

            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(implicitWidth, parent.width)

            QtControls2.TabButton {
                width: implicitWidth
                text: i18n("Wallpapers")
            }

            QtControls2.TabButton {
                width: implicitWidth
                text: i18n("Filters")
            }

            QtControls2.TabButton {
                width: implicitWidth
                text: i18n("Slideshow")
            }

            QtControls2.TabButton {
                width: implicitWidth
                text: i18n("Desktop")
            }

            QtControls2.TabButton {
                width: implicitWidth
                text: i18n("Storage")
            }

            QtControls2.TabButton {
                width: implicitWidth
                text: i18n("Maintenance")
            }
        }

    }

    StackLayout {
        id: tabs

        Layout.fillWidth: true
        Layout.preferredHeight: 420
        Layout.minimumHeight: 320
        visible: !root.uiSimple
        currentIndex: tabBar.currentIndex

        // Wallpapers
        QtControls2.ScrollView {
            id: sourceScroll

            contentWidth: availableWidth
            clip: true

            Kirigami.FormLayout {
                id: sourceForm

                width: sourceScroll.availableWidth
                twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Source")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.ComboBox {
                    id: browseModeCombo

                    Kirigami.FormData.label: i18n("Browse mode:")
                    visible: rowVisible(["browse", "mode", "source", "search", "collection", "playlist", "offline", "favorites", "similar", "local", "folder"])
                    textRole: "label"
                    valueRole: "value"
                    model: [{
                        "label": i18n("Search"),
                        "value": "search"
                    }, {
                        "label": i18n("More like current"),
                        "value": "similar"
                    }, {
                        "label": i18n("Collection"),
                        "value": "collection"
                    }, {
                        "label": i18n("Favorites"),
                        "value": "favorites"
                    }, {
                        "label": i18n("Offline playlist"),
                        "value": "playlist"
                    }, {
                        "label": i18n("Local folder"),
                        "value": "local"
                    }]
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: browseModeCombo.currentValue === "playlist" && rowVisible(["playlist", "offline", "cache", "pinned"])
                    text: i18n("Cycles the disk cache (and optional pinned-only subset) with no network fetches. Pin wallpapers under Storage → Cache manager.")
                }

                QtControls2.CheckBox {
                    id: playlistPinnedCheck
                    Kirigami.FormData.label: i18n("Playlist pins:")
                    text: i18n("Only play pinned cache entries")
                    visible: browseModeCombo.currentValue === "playlist" && rowVisible(["playlist", "pinned", "cache", "offline"])
                }

                QtControls2.TextField {
                    id: offlineTagQueryField
                    Kirigami.FormData.label: i18n("Offline tag filter:")
                    placeholderText: i18n("mountains nature")
                    visible: (browseModeCombo.currentValue === "playlist" || offlineOnlyCheck.checked)
                        && rowVisible(["offline", "tag", "filter", "playlist", "cache"])
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: offlineTagQueryField.visible
                    text: i18n("Only cycle cached wallpapers whose stored tags contain all these words.")
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: browseModeCombo.currentValue === "similar"
                    text: i18n("Keeps searching for wallpapers similar to the one on screen (like:ID). Start in Search or Collection mode first if the screen is empty.")
                }

                QtControls2.TextField {
                    id: searchTextField

                    Kirigami.FormData.label: i18n("Search string:")
                    placeholderText: i18n("Tags, keywords, e.g. nature anime")
                    visible: browseModeCombo.currentValue === "search" && fieldVisible(["search", "tags", "query"])
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Test search:")
                    text: searchValidator.checking ? i18n("Testing…") : i18n("Test search")
                    visible: !root.uiSimple && browseModeCombo.currentValue === "search"
                    enabled: !searchValidator.checking
                    onClicked: searchValidator.testSearch()
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: browseModeCombo.currentValue === "search" && searchValidator.statusText !== ""
                    text: searchValidator.statusText
                }

                QtControls2.CheckBox {
                    id: wallpaperOfDayCheck

                    Kirigami.FormData.label: i18n("Wallpaper of the day:")
                    text: i18n("Use today's Wallhaven toplist (overrides sorting)")
                    visible: browseModeCombo.currentValue === "search" && fieldVisible(["toplist", "daily", "wotd"])
                }

                QtControls2.SpinBox {
                    id: favoritesRefreshSpin

                    Kirigami.FormData.label: i18n("Favorites refresh (min):")
                    from: 0
                    to: 1440
                    visible: browseModeCombo.currentValue === "favorites" && fieldVisible(["favorites", "refresh"])
                }

                QtControls2.TextField {
                    id: collectionUserField

                    Kirigami.FormData.label: i18n("Collection user:")
                    placeholderText: i18n("Username for collection/favorites override")
                    visible: browseModeCombo.currentValue !== "search" && browseModeCombo.currentValue !== "playlist" && browseModeCombo.currentValue !== "similar"
                        && rowVisible(["collection", "user", "favorites"])
                }

                QtControls2.TextField {
                    id: collectionIdField

                    Kirigami.FormData.label: i18n("Collection ID:")
                    visible: browseModeCombo.currentValue === "collection" && rowVisible(["collection", "id"])
                }

                QtControls2.TextField {
                    id: collectionUrlField

                    Kirigami.FormData.label: i18n("Collection URL:")
                    placeholderText: i18n("https://wallhaven.cc/collections/user/12345")
                    visible: browseModeCombo.currentValue === "collection" && rowVisible(["collection", "url", "share"])
                    text: root.collectionUrlFieldText
                    onTextChanged: root.collectionUrlFieldText = text
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Apply URL:")
                    text: i18n("Parse collection URL")
                    visible: browseModeCombo.currentValue === "collection" && rowVisible(["collection", "url", "share"])
                    enabled: collectionUrlField.text.trim() !== ""
                    onClicked: collectionsLoader.applyShareUrl(collectionUrlField.text.trim())
                }

                QtControls2.Button {
                    id: loadCollectionsButton

                    Kirigami.FormData.label: i18n("Collections:")
                    text: collectionsLoader.loading ? i18n("Loading…") : i18n("Load collections")
                    visible: browseModeCombo.currentValue === "collection" && rowVisible(["collection", "load", "browse"])
                    enabled: !collectionsLoader.loading
                        && (root.effectiveApiKey !== "" || collectionUserField.text.trim() !== "")
                    onClicked: collectionsLoader.refresh()
                }

                QtControls2.TextField {
                    id: collectionFilterField

                    Kirigami.FormData.label: i18n("Filter collections:")
                    placeholderText: i18n("Filter by name, id, or username")
                    visible: browseModeCombo.currentValue === "collection" && collectionsLoader.allEntries.length > 0
                        && rowVisible(["collection", "filter", "search", "find"])
                    onTextChanged: {
                        root.collectionSearchQuery = text.trim();
                        collectionsLoader.applyFilter();
                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: browseModeCombo.currentValue === "collection" && rowVisible(["collection"])
                    text: i18n("With an API key, loads your collections. Or enter a username / paste a collection URL to browse public collections, then filter by name.")
                }

                QtControls2.ComboBox {
                    id: collectionPickerCombo

                    Kirigami.FormData.label: i18n("Pick collection:")
                    textRole: "display"
                    visible: browseModeCombo.currentValue === "collection" && collectionsLoader.entries.length > 0
                        && rowVisible(["collection", "pick"])
                    model: collectionsLoader.entries
                    onActivated: collectionsLoader.applySelection(currentIndex)
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: browseModeCombo.currentValue === "collection" && collectionsLoader.errorText !== ""
                        && rowVisible(["collection"])
                    text: collectionsLoader.errorText
                }

                QtControls2.CheckBox {
                    id: collectionRotationCheck

                    Kirigami.FormData.label: i18n("Rotate collections:")
                    text: i18n("Cycle through multiple collections on each advance")
                    visible: browseModeCombo.currentValue === "collection" && rowVisible(["collection", "rotate"])
                }

                QtControls2.TextArea {
                    id: collectionRotationField

                    Kirigami.FormData.label: i18n("Collection list:")
                    placeholderText: i18n("username/id per line (optional # label)")
                    visible: browseModeCombo.currentValue === "collection" && rowVisible(["collection", "rotate", "list"])
                    enabled: collectionRotationCheck.checked
                    text: root.collectionRotationText()
                    Binding on text {
                        when: !collectionRotationField.activeFocus
                        value: root.collectionRotationText()
                    }
                    onEditingFinished: root.persistCollectionRotation(text)
                }

                QtControls2.TextField {
                    id: localFolderField
                    Kirigami.FormData.label: i18n("Local folder:")
                    placeholderText: i18n("/home/you/Pictures/Wallpapers")
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "folder", "path"])
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    text: i18n("Browse…")
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "folder", "path", "browse"])
                    onClicked: localFolderDialog.open()
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "folder"])
                    text: i18n("Cycles JPG/PNG/WebP files under this folder (home directory only). No Wallhaven network requests.")
                }

                QtControls2.SpinBox {
                    id: localFolderDepthSpin
                    Kirigami.FormData.label: i18n("Folder depth:")
                    from: 0
                    to: 8
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "folder", "depth"])
                }

                QtControls2.TextField {
                    id: localFolderExcludeField
                    Kirigami.FormData.label: i18n("Exclude paths:")
                    placeholderText: i18n("thumbnails, .git, Screenshots")
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "folder", "exclude"])
                }

                QtControls2.TextField {
                    id: localPlaylistNameField
                    Kirigami.FormData.label: i18n("Save playlist as:")
                    placeholderText: i18n("Desktop Art")
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "playlist", "folder"])
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    text: i18n("Save local playlist")
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "playlist", "folder"])
                    enabled: localPlaylistNameField.text.trim() !== "" && localFolderField.text.trim() !== ""
                    onClicked: root.saveCurrentLocalPlaylist()
                }

                QtControls2.ComboBox {
                    id: localPlaylistCombo
                    Kirigami.FormData.label: i18n("Local playlists:")
                    textRole: "name"
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "playlist", "folder"])
                    model: root.currentLocalPlaylists()
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    text: i18n("Apply local playlist")
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "playlist", "folder"])
                    enabled: localPlaylistCombo.currentIndex >= 0
                    onClicked: {
                        var entries = root.currentLocalPlaylists();
                        if (localPlaylistCombo.currentIndex < 0 || localPlaylistCombo.currentIndex >= entries.length)
                            return;
                        var pl = entries[localPlaylistCombo.currentIndex];
                        Wallhaven.applyLocalPlaylist(pl, wallpaperConfiguration);
                        localFolderField.text = pl.path || "";
                        localFolderDepthSpin.value = pl.maxDepth || 3;
                        localFolderExcludeField.text = pl.exclude || "";
                        root.setComboValue(localSortingsCombo, pl.sortings || "ascending");
                        root.setComboValue(browseModeCombo, "local");
                        localPlaylistCombo.model = root.currentLocalPlaylists();
                        importExportStatus.text = i18n("Applied local playlist \"%1\".", pl.name);
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    text: i18n("Delete local playlist")
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "playlist", "folder"])
                    enabled: localPlaylistCombo.currentIndex >= 0
                    onClicked: {
                        var entries = root.currentLocalPlaylists().slice();
                        if (localPlaylistCombo.currentIndex < 0 || localPlaylistCombo.currentIndex >= entries.length)
                            return;
                        var name = entries[localPlaylistCombo.currentIndex].name;
                        entries.splice(localPlaylistCombo.currentIndex, 1);
                        root.persistLocalPlaylists(entries);
                        localPlaylistCombo.model = entries;
                        localPlaylistCombo.currentIndex = -1;
                        importExportStatus.text = i18n("Deleted local playlist \"%1\".", name);
                    }
                }

                QtControls2.ComboBox {
                    id: localSortingsCombo

                    Kirigami.FormData.label: i18n("Local sorting:")
                    visible: browseModeCombo.currentValue === "local" && rowVisible(["local", "sorting"])
                    textRole: "label"
                    valueRole: "value"
                    model: [{
                        "label": i18n("Ascending"),
                        "value": "ascending"
                    }, {
                        "label": i18n("Descending"),
                        "value": "descending"
                    }, {
                        "label": i18n("Random"),
                        "value": "random"
                    }]
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Sorting")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.ComboBox {
                    id: sortingsCombo

                    Kirigami.FormData.label: i18n("API sorting:")
                    textRole: "label"
                    valueRole: "value"
                    visible: !root.uiSimple && browseModeCombo.currentValue === "search"
                    model: [{
                        "label": i18n("Random"),
                        "value": "random"
                    }, {
                        "label": i18n("Date added"),
                        "value": "date_added"
                    }, {
                        "label": i18n("Relevance"),
                        "value": "relevance"
                    }, {
                        "label": i18n("Views"),
                        "value": "views"
                    }, {
                        "label": i18n("Favorites"),
                        "value": "favorites"
                    }, {
                        "label": i18n("Toplist"),
                        "value": "toplist"
                    }]
                }

                QtControls2.ComboBox {
                    id: topRangeCombo

                    Kirigami.FormData.label: i18n("Toplist range:")
                    textRole: "label"
                    valueRole: "value"
                    visible: browseModeCombo.currentValue === "search" && !root.uiSimple && sortingsCombo.currentValue === "toplist"
                    model: [{
                        "label": "1d",
                        "value": "1d"
                    }, {
                        "label": "1w",
                        "value": "1w"
                    }, {
                        "label": "1M",
                        "value": "1M"
                    }, {
                        "label": "3M",
                        "value": "3M"
                    }, {
                        "label": "1y",
                        "value": "1y"
                    }]
                }

                QtControls2.ComboBox {
                    id: orderCombo

                    Kirigami.FormData.label: i18n("API order:")
                    textRole: "label"
                    valueRole: "value"
                    visible: !root.uiSimple && browseModeCombo.currentValue === "search"
                    model: [{
                        "label": i18n("Descending"),
                        "value": "desc"
                    }, {
                        "label": i18n("Ascending"),
                        "value": "asc"
                    }]
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Saved searches & presets")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.TextField {
                    id: savedSearchNameField

                    Kirigami.FormData.label: i18n("Saved search:")
                    visible: rowVisible(["saved", "search", "history"])
                    placeholderText: i18n("Name for current search")
                    text: root.savedSearchNameFieldText
                    onTextChanged: root.savedSearchNameFieldText = text
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    visible: rowVisible(["saved", "search"])
                    text: i18n("Save current search")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.saveCurrentAsSavedSearch)
                            liveWallpaper.saveCurrentAsSavedSearch(savedSearchNameField.text);
                    }
                }

                QtControls2.TextField {
                    id: presetNameField

                    Kirigami.FormData.label: i18n("Preset name:")
                    placeholderText: i18n("e.g. Anime night")
                    visible: root.searchFilters
                }

                QtControls2.ComboBox {
                    id: presetCombo

                    Kirigami.FormData.label: i18n("Saved presets:")
                    textRole: "name"
                    visible: root.searchFilters
                    model: root.currentPresets()
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Save preset:")
                    text: i18n("Save current search")
                    visible: root.searchFilters
                    onClicked: {
                        var name = presetNameField.text.trim();
                        if (!name)
                            return ;

                        var presets = root.currentPresets().slice();
                        var preset = Wallhaven.buildPresetFromConfig(name, root.buildCurrentConfigObject());
                        if (liveWallpaper && liveWallpaper.currentWallpaperId
                                && liveWallpaper.currentWallpaperId !== "wallpaper")
                            preset.SampleWallpaperId = liveWallpaper.currentWallpaperId;
                        var replaced = false;
                        for (var i = 0; i < presets.length; i++) {
                            if (presets[i].name === name) {
                                presets[i] = preset;
                                replaced = true;
                                break;
                            }
                        }
                        if (!replaced)
                            presets.push(preset);

                        root.persistPresets(presets);
                        var idx = -1;
                        for (var j = 0; j < presets.length; j++) {
                            if (presets[j].name === name) {
                                idx = j;
                                break;
                            }
                        }
                        presetCombo.currentIndex = idx;
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Apply preset:")
                    text: i18n("Apply selected preset")
                    visible: root.searchFilters
                    enabled: presetCombo.currentIndex >= 0
                    onClicked: root.applySearchPreset(root.currentPresets()[presetCombo.currentIndex])
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Delete preset:")
                    text: i18n("Delete selected preset")
                    visible: root.searchFilters
                    enabled: presetCombo.currentIndex >= 0
                    onClicked: {
                        var presets = root.currentPresets().slice();
                        presets.splice(presetCombo.currentIndex, 1);
                        root.persistPresets(presets);
                        presetCombo.currentIndex = -1;
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Share preset:")
                    text: i18n("Copy preset share URL")
                    visible: root.searchFilters
                    enabled: presetCombo.currentIndex >= 0
                    onClicked: root.shareSelectedPresetUrl()
                }

                QtControls2.TextField {
                    id: presetUrlField

                    Kirigami.FormData.label: i18n("Preset URL:")
                    placeholderText: i18n("wallhaven://preset/… or https://…/preset.json")
                    visible: root.searchFilters
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Import URL:")
                    text: i18n("Import preset from URL")
                    visible: root.searchFilters
                    enabled: presetUrlField.text.trim() !== "" && liveWallpaper !== null
                    onClicked: root.importPresetFromUrlField()
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: root.searchFilters
                    text: i18n("Accepts wallhaven:// share links or raw JSON from https (GitHub raw, gist, pastebin, etc.).")
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Import curated:")
                    text: i18n("Import curated presets")
                    visible: root.searchFilters
                    onClicked: root.importCuratedPresets()
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Import community:")
                    text: i18n("Import community presets")
                    visible: root.searchFilters
                    onClicked: root.importCommunityPresets()
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("Preset browser:")
                    visible: root.searchFilters
                    text: i18n("Bundled packs (one-click import):")
                }

                QtControls2.TextField {
                    id: presetBrowserFilterField
                    Kirigami.FormData.label: i18n("Find preset:")
                    placeholderText: i18n("name or search words")
                    visible: root.searchFilters
                    text: root.presetBrowserFilter
                    onTextChanged: root.presetBrowserFilter = text
                }

                Flow {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    visible: root.searchFilters
                    spacing: Kirigami.Units.smallSpacing

                    Repeater {
                        model: {
                            var all = Wallhaven.bundledCuratedPresets().concat(Wallhaven.bundledCommunityPresets());
                            var q = String(root.presetBrowserFilter || "").trim().toLowerCase();
                            if (!q)
                                return all;
                            return all.filter(function(p) {
                                if (!p) return false;
                                var hay = [p.name || "", p.SearchText || ""].join(" ").toLowerCase();
                                return hay.indexOf(q) !== -1;
                            });
                        }

                        delegate: QtControls2.ItemDelegate {
                            width: 104
                            height: 88
                            padding: 4
                            onClicked: {
                                var merged = Wallhaven.mergePresetLists(root.currentPresets(), [modelData]);
                                root.persistPresets(merged);
                                importExportStatus.text = i18n("Imported preset \"%1\".", modelData.name);
                            }

                            contentItem: Column {
                                spacing: 2
                                Item {
                                    width: 96
                                    height: 54
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 4
                                        color: Wallhaven.presetAccentColor(modelData)
                                    }
                                    Image {
                                        id: presetThumb
                                        anchors.fill: parent
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                        source: Wallhaven.presetPreviewThumbUrl(modelData)
                                        visible: status === Image.Ready
                                    }
                                    QtControls2.Label {
                                        anchors.centerIn: parent
                                        visible: presetThumb.status !== Image.Ready
                                        color: "#ffffff"
                                        font.pointSize: 8
                                        text: (modelData.CategoryAnime ? "A" : "")
                                            + (modelData.CategoryPeople ? "P" : "")
                                            + (modelData.CategoryGeneral !== false ? "G" : "")
                                    }
                                }
                                QtControls2.Label {
                                    width: 96
                                    elide: Text.ElideRight
                                    font.pointSize: 7
                                    text: modelData.name
                                }
                            }
                        }
                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: root.searchFilters && importExportStatus.text !== ""
                    text: importExportStatus.text
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Automatic search changes")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: i18n("Time-of-day searches apply in Search mode only (6am–8pm day, otherwise night).")
                }

                QtControls2.CheckBox {
                    id: timeOfDayCheck

                    Kirigami.FormData.label: i18n("Time of day:")
                    visible: advancedVisible(["time", "day"])
                    text: i18n("Use separate day/night searches")
                }

                QtControls2.TextField {
                    id: daySearchField

                    Kirigami.FormData.label: i18n("Day search:")
                    visible: advancedVisible(["day", "search"])
                    placeholderText: i18n("6am–8pm")
                    enabled: timeOfDayCheck.checked
                }

                QtControls2.TextField {
                    id: nightSearchField

                    Kirigami.FormData.label: i18n("Night search:")
                    visible: advancedVisible(["night", "search"])
                    placeholderText: i18n("8pm–6am")
                    enabled: timeOfDayCheck.checked
                }

                QtControls2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: i18n("Weekday/weekend searches apply in Search mode when time-of-day is disabled.")
                }

                QtControls2.CheckBox {
                    id: scheduleCheck

                    Kirigami.FormData.label: i18n("Week schedule:")
                    visible: advancedVisible(["week", "schedule"])
                    text: i18n("Use separate weekday/weekend searches")
                    enabled: !timeOfDayCheck.checked
                }

                QtControls2.TextField {
                    id: weekdaySearchField

                    Kirigami.FormData.label: i18n("Weekday search:")
                    visible: advancedVisible(["weekday", "search"])
                    placeholderText: i18n("Mon–Fri")
                    enabled: scheduleCheck.checked && !timeOfDayCheck.checked
                }

                QtControls2.TextField {
                    id: weekendSearchField

                    Kirigami.FormData.label: i18n("Weekend search:")
                    visible: advancedVisible(["weekend", "search"])
                    placeholderText: i18n("Sat–Sun")
                    enabled: scheduleCheck.checked && !timeOfDayCheck.checked
                }

                QtControls2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: i18n("Auto-switch the search on a specific date. One per line: date|search query|optional label. MM-DD repeats every year (birthdays, holidays); YYYY-MM-DD fires once.")
                }

                QtControls2.TextArea {
                    id: timeCapsuleField

                    Kirigami.FormData.label: i18n("Time capsules:")
                    visible: advancedVisible(["time", "capsules"])
                    placeholderText: i18n("12-25|christmas snow|Holiday surprise — 2026-09-01|back to school city")
                    text: root.timeCapsuleText()
                    Binding on text {
                        when: !timeCapsuleField.activeFocus
                        value: root.timeCapsuleText()
                    }
                    onEditingFinished: root.persistTimeCapsules(text)
                }

                QtControls2.CheckBox {
                    id: weatherReactiveCheck

                    Kirigami.FormData.label: i18n("Weather-reactive search:")
                    visible: advancedVisible(["weather", "reactive", "search"])
                    text: i18n("Bias search toward rain/snow/storm tags matching local weather")
                }

                QtControls2.TextField {
                    id: weatherLocationField

                    Kirigami.FormData.label: i18n("Weather location:")
                    visible: advancedVisible(["weather", "location"])
                    placeholderText: i18n("City name, or \"lat,lon\"")
                    enabled: weatherReactiveCheck.checked
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: weatherReactiveCheck.checked
                    text: i18n("Uses the free Open-Meteo API (no key required); location is geocoded once and cached.")
                }
            }

        }

        // Filters
        QtControls2.ScrollView {
            id: filtersScroll

            contentWidth: availableWidth
            clip: true

            Kirigami.FormLayout {
                id: filtersForm

                width: filtersScroll.availableWidth
                twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

                Kirigami.InlineMessage {
                    Layout.fillWidth: true
                    visible: !root.searchFilters && !root.uiSimple
                    type: Kirigami.MessageType.Information
                    text: i18n("Category, purity, ratio, color, blacklist, and time-of-day filters apply to Search mode only. Collection and Favorites use the collection API as-is.")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Categories")
                    Kirigami.FormData.isSection: true
                    visible: root.searchFilters && root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: generalCheck

                    Kirigami.FormData.label: i18n("General:")
                    text: i18n("Enabled")
                    visible: root.searchFilters
                }

                QtControls2.CheckBox {
                    id: animeCheck

                    Kirigami.FormData.label: i18n("Anime:")
                    text: i18n("Enabled")
                    visible: root.searchFilters
                }

                QtControls2.CheckBox {
                    id: peopleCheck

                    Kirigami.FormData.label: i18n("People:")
                    text: i18n("Enabled")
                    visible: root.searchFilters
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Purity")
                    Kirigami.FormData.isSection: true
                    visible: root.searchFilters && root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: sfwCheck

                    Kirigami.FormData.label: i18n("SFW:")
                    text: i18n("Enabled")
                    visible: root.searchFilters
                }

                QtControls2.CheckBox {
                    id: sketchyCheck

                    Kirigami.FormData.label: i18n("Sketchy:")
                    text: i18n("Enabled")
                    visible: root.searchFilters
                }

                QtControls2.CheckBox {
                    id: nsfwCheck

                    Kirigami.FormData.label: i18n("NSFW:")
                    text: i18n("Enabled")
                    visible: root.searchFilters
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Resolution & Ratio")
                    Kirigami.FormData.isSection: true
                    visible: root.searchFilters && root.settingsFilter === ""
                }

                QtControls2.TextField {
                    id: minWidthField

                    Kirigami.FormData.label: i18n("Min width:")
                    placeholderText: i18n("Empty = screen width")
                    visible: root.searchFilters
                }

                QtControls2.TextField {
                    id: minHeightField

                    Kirigami.FormData.label: i18n("Min height:")
                    placeholderText: i18n("Empty = screen height")
                    visible: root.searchFilters
                }

                QtControls2.TextField {
                    id: resolutionsField

                    Kirigami.FormData.label: i18n("Exact resolutions:")
                    placeholderText: i18n("e.g. 1920x1080,2560x1440")
                    visible: root.searchFilters
                }

                QtControls2.ComboBox {
                    id: ratioCombo

                    Kirigami.FormData.label: i18n("Ratio:")
                    textRole: "label"
                    valueRole: "value"
                    visible: root.searchFilters
                    model: [{
                        "label": i18n("All wide"),
                        "value": "landscape"
                    }, {
                        "label": "16×9",
                        "value": "16x9"
                    }, {
                        "label": "21×9",
                        "value": "21x9"
                    }, {
                        "label": "32×9",
                        "value": "32x9"
                    }, {
                        "label": i18n("All portrait"),
                        "value": "portrait"
                    }, {
                        "label": "9×16",
                        "value": "9x16"
                    }]
                }

                QtControls2.ComboBox {
                    id: fileTypeCombo

                    Kirigami.FormData.label: i18n("File type:")
                    textRole: "label"
                    valueRole: "value"
                    visible: root.searchFilters
                    model: [{
                        "label": i18n("Any"),
                        "value": ""
                    }, {
                        "label": "JPEG",
                        "value": "jpg"
                    }, {
                        "label": "PNG",
                        "value": "png"
                    }, {
                        "label": "WebP",
                        "value": "webp"
                    }]
                }

                QtControls2.ComboBox {
                    id: colorCombo

                    Kirigami.FormData.label: i18n("Color:")
                    textRole: "label"
                    valueRole: "value"
                    visible: root.searchFilters
                    model: [{
                        "label": i18n("Any"),
                        "value": ""
                    }, {
                        "label": i18n("System color scheme"),
                        "value": "system"
                    }, {
                        "label": i18n("Red"),
                        "value": "660000"
                    }, {
                        "label": i18n("Dark Red"),
                        "value": "990000"
                    }, {
                        "label": i18n("Bright Red"),
                        "value": "cc0000"
                    }, {
                        "label": i18n("Pink Red"),
                        "value": "cc3333"
                    }, {
                        "label": i18n("Pink"),
                        "value": "ea4c88"
                    }, {
                        "label": i18n("Purple"),
                        "value": "993399"
                    }, {
                        "label": i18n("Dark Purple"),
                        "value": "663399"
                    }, {
                        "label": i18n("Blue Purple"),
                        "value": "333399"
                    }, {
                        "label": i18n("Blue"),
                        "value": "0066cc"
                    }, {
                        "label": i18n("Cyan Blue"),
                        "value": "0099cc"
                    }, {
                        "label": i18n("Teal"),
                        "value": "66cccc"
                    }, {
                        "label": i18n("Green"),
                        "value": "77cc33"
                    }, {
                        "label": i18n("Dark Green"),
                        "value": "669900"
                    }, {
                        "label": i18n("Forest"),
                        "value": "336600"
                    }, {
                        "label": i18n("Olive"),
                        "value": "666600"
                    }, {
                        "label": i18n("Yellow Green"),
                        "value": "999900"
                    }, {
                        "label": i18n("Yellow"),
                        "value": "cccc33"
                    }, {
                        "label": i18n("Bright Yellow"),
                        "value": "ffff00"
                    }, {
                        "label": i18n("Gold"),
                        "value": "ffcc33"
                    }, {
                        "label": i18n("Orange"),
                        "value": "ff9900"
                    }, {
                        "label": i18n("Dark Orange"),
                        "value": "ff6600"
                    }, {
                        "label": i18n("Brown"),
                        "value": "cc6633"
                    }, {
                        "label": i18n("Tan"),
                        "value": "996633"
                    }, {
                        "label": i18n("Dark Brown"),
                        "value": "663300"
                    }, {
                        "label": i18n("Black"),
                        "value": "000000"
                    }, {
                        "label": i18n("Gray"),
                        "value": "999999"
                    }, {
                        "label": i18n("Light Gray"),
                        "value": "cccccc"
                    }, {
                        "label": i18n("White"),
                        "value": "ffffff"
                    }, {
                        "label": i18n("Slate"),
                        "value": "424153"
                    }]
                }

                QtControls2.CheckBox {
                    id: smartColorCheck

                    Kirigami.FormData.label: i18n("Smart color search:")
                    visible: advancedVisible(["smart", "color", "search"])
                    text: i18n("Set color filter from current wallpaper palette")
                }

                QtControls2.CheckBox {
                    id: preferSharpMatchesCheck

                    Kirigami.FormData.label: i18n("Sharpness:")
                    visible: rowVisible(["image", "quality"])
                    text: i18n("Prefer sharper matches (bias random picks toward images that fit your screen size and aspect ratio without heavy upscaling or cropping)")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Tags & blocking")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.TextField {
                    id: tagFavoritesField

                    Kirigami.FormData.label: i18n("Favorite tags:")
                    placeholderText: i18n("Comma-separated tags boosted in search")
                    visible: root.searchFilters
                    text: root.favoriteTagsText()
                    Binding on text {
                        when: !tagFavoritesField.activeFocus
                        value: root.favoriteTagsText()
                    }
                    onEditingFinished: root.persistFavoriteTags(text)
                }

                QtControls2.TextField {
                    id: tagBlocklistField

                    Kirigami.FormData.label: i18n("Tag blocklist:")
                    placeholderText: i18n("Comma-separated tags to exclude, e.g. nsfw, text")
                    visible: root.searchFilters
                    text: root.tagBlocklistText()
                    Binding on text {
                        when: !tagBlocklistField.activeFocus
                        value: root.tagBlocklistText()
                    }
                    onEditingFinished: root.persistTagBlocklist(text)
                }

                QtControls2.CheckBox {
                    id: blacklistCheck

                    Kirigami.FormData.label: i18n("Account blacklist:")
                    text: i18n("Apply Wallhaven tag blacklist (Search + API key)")
                    visible: root.searchFilters
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("Blocked IDs:")
                    visible: advancedVisible(["blocked", "ids"])
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: wallpaperConfiguration ? i18n("%1 blocked wallpaper(s)", Wallhaven.parseBlockedIds(wallpaperConfiguration.BlockedIdsJson || "[]").length) : i18n("Apply Wallhaven as the wallpaper type to manage the blocklist.")
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Clear blocklist:")
                    visible: advancedVisible(["clear", "blocklist"])
                    text: i18n("Clear blocklist")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.clearBlockedIds)
                            liveWallpaper.clearBlockedIds();

                    }
                }

                QtControls2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: i18n("Block the current wallpaper from desktop Wallpaper Actions. Blocked IDs are skipped during search.")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Repeats")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: dedupCheck

                    Kirigami.FormData.label: i18n("Duplicates:")
                    visible: rowVisible(["duplicates"])
                    text: i18n("Avoid recent duplicates (saved across restarts, up to 2000 IDs)")
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("Seen history:")
                    visible: rowVisible(["seen", "history"])
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: liveWallpaper
                        ? i18n("%1 wallpaper IDs remembered", liveWallpaper.seenIdsCount || 0)
                        : i18n("Open wallpaper settings while Wallhaven is active to see the count")
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    text: i18n("Clear seen history")
                    enabled: liveWallpaper !== null && (liveWallpaper.seenIdsCount || 0) > 0
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.clearSeenHistory)
                            liveWallpaper.clearSeenHistory();
                    }
                }
            }

        }

        // Slideshow
        QtControls2.ScrollView {
            id: slideshowScroll

            contentWidth: availableWidth
            clip: true

            Kirigami.FormLayout {
                id: slideshowForm

                width: slideshowScroll.availableWidth
                twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Timing")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.SpinBox {
                    id: intervalSpin

                    Kirigami.FormData.label: i18n("Interval (min):")
                    visible: rowVisible(["interval", "min"])
                    from: 0
                    to: 10080
                }

                QtControls2.CheckBox {
                    id: slideshowPausedCheck

                    Kirigami.FormData.label: i18n("Pause:")
                    visible: rowVisible(["pause"])
                    text: i18n("Pause automatic slideshow")
                    enabled: intervalSpin.value > 0
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    text: i18n("0 = manual only. Pause also available from desktop Wallpaper Actions.")
                    opacity: 0.7
                    wrapMode: Text.WordWrap
                }

                QtControls2.SpinBox {
                    id: jitterSpin

                    Kirigami.FormData.label: i18n("Interval jitter (%):")
                    visible: advancedVisible(["interval", "jitter"])
                    from: 0
                    to: 50
                }

                QtControls2.SpinBox {
                    id: dayIntervalSpin

                    Kirigami.FormData.label: i18n("Day interval (min):")
                    visible: advancedVisible(["day", "interval", "min"])
                    from: 0
                    to: 10080
                }

                QtControls2.SpinBox {
                    id: nightIntervalSpin

                    Kirigami.FormData.label: i18n("Night interval (min):")
                    visible: advancedVisible(["night", "interval", "min"])
                    from: 0
                    to: 10080
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    text: i18n("Day/night intervals override the base interval when set (6am–8pm = day).")
                    opacity: 0.7
                    wrapMode: Text.WordWrap
                    visible: advancedVisible(["day", "night", "interval"])
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Pause automatically")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: pauseInactiveCheck

                    Kirigami.FormData.label: i18n("Screen lock pause:")
                    visible: advancedVisible(["screen", "lock", "pause"])
                    text: i18n("Pause the slideshow while the screen is locked")
                }

                QtControls2.CheckBox {
                    id: pauseIdleCheck

                    Kirigami.FormData.label: i18n("Idle pause:")
                    visible: advancedVisible(["idle", "pause"])
                    text: i18n("Pause when the session has been idle for several minutes")
                }

                QtControls2.SpinBox {
                    id: idlePauseMinutesSpin

                    Kirigami.FormData.label: i18n("Idle threshold (min):")
                    visible: advancedVisible(["idle", "threshold", "min"])
                    from: 1
                    to: 120
                    enabled: pauseIdleCheck.checked
                }

                QtControls2.CheckBox {
                    id: pauseBatteryCheck

                    Kirigami.FormData.label: i18n("Battery pause:")
                    visible: advancedVisible(["battery", "pause"])
                    text: i18n("Pause slideshow on low battery")
                }

                QtControls2.SpinBox {
                    id: batteryThresholdSpin

                    Kirigami.FormData.label: i18n("Battery threshold (%):")
                    visible: advancedVisible(["battery", "threshold"])
                    from: 5
                    to: 80
                    enabled: pauseBatteryCheck.checked
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Transitions & motion")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.ComboBox {
                    id: transitionCombo

                    Kirigami.FormData.label: i18n("Transition:")
                    visible: advancedVisible(["transition"])
                    textRole: "label"
                    valueRole: "value"
                    model: [{
                        "label": i18n("Crossfade"),
                        "value": "crossfade"
                    }, {
                        "label": i18n("Fade through black"),
                        "value": "fadeblack"
                    }, {
                        "label": i18n("Slide"),
                        "value": "slide"
                    }, {
                        "label": i18n("Zoom"),
                        "value": "zoom"
                    }, {
                        "label": i18n("Random"),
                        "value": "random"
                    }, {
                        "label": i18n("Instant"),
                        "value": "instant"
                    }]
                }

                QtControls2.SpinBox {
                    id: crossfadeSpin

                    Kirigami.FormData.label: i18n("Crossfade (ms):")
                    visible: advancedVisible(["crossfade", "ms"])
                    from: 0
                    to: 3000
                    stepSize: 100
                }

                QtControls2.CheckBox {
                    id: kenBurnsCheck

                    Kirigami.FormData.label: i18n("Ken Burns:")
                    visible: advancedVisible(["ken", "burns"])
                    text: i18n("Slow pan/zoom")
                }

                QtControls2.SpinBox {
                    id: kenBurnsSpeedSpin

                    Kirigami.FormData.label: i18n("Ken Burns speed:")
                    visible: advancedVisible(["ken", "burns", "speed"])
                    from: 1
                    to: 100
                    enabled: kenBurnsCheck.checked
                }

                QtControls2.CheckBox {
                    id: musicReactiveCheck

                    Kirigami.FormData.label: i18n("Music-reactive pacing:")
                    visible: advancedVisible(["music", "reactive", "pacing"])
                    text: i18n("Speed up Ken Burns panning while music is playing (via MPRIS)")
                    enabled: kenBurnsCheck.checked
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: !kenBurnsCheck.checked
                    text: i18n("Enable Ken Burns above for music-reactive pacing to take effect.")
                }

                QtControls2.SpinBox {
                    id: musicReactiveIntensitySpin

                    Kirigami.FormData.label: i18n("Music reactivity (%):")
                    visible: advancedVisible(["music", "reactivity"])
                    from: 0
                    to: 100
                    enabled: musicReactiveCheck.checked && kenBurnsCheck.checked
                }

                QtControls2.CheckBox {
                    id: parallaxCheck

                    Kirigami.FormData.label: i18n("Parallax:")
                    visible: advancedVisible(["parallax"])
                    text: i18n("Slowly pan across the wallpaper")
                }

                QtControls2.SpinBox {
                    id: parallaxStrengthSpin

                    Kirigami.FormData.label: i18n("Parallax strength:")
                    visible: advancedVisible(["parallax", "strength"])
                    from: 0
                    to: 100
                    enabled: parallaxCheck.checked
                }

                QtControls2.CheckBox {
                    id: reducedMotionCheck

                    Kirigami.FormData.label: i18n("Reduced motion:")
                    visible: rowVisible(["reduced", "motion", "accessibility", "a11y"])
                    text: i18n("Disable Ken Burns and parallax motion (accessibility / battery)")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Image")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.ComboBox {
                    id: qualityCombo

                    Kirigami.FormData.label: i18n("Download size:")
                    visible: advancedVisible(["image", "quality"])
                    textRole: "label"
                    valueRole: "value"
                    model: [{
                        "label": i18n("Small (thumbnail, low bandwidth)"),
                        "value": "small"
                    }, {
                        "label": i18n("Large (full wallpaper)"),
                        "value": "large"
                    }, {
                        "label": i18n("Original (full wallpaper)"),
                        "value": "original"
                    }]
                }

                QtControls2.CheckBox {
                    id: imageEnhanceCheck

                    Kirigami.FormData.label: i18n("Image enhance:")
                    visible: advancedVisible(["image", "enhance"])
                    text: i18n("Apply brightness/contrast/saturation adjustments to the wallpaper")
                }

                QtControls2.SpinBox {
                    id: enhanceBrightnessSpin

                    Kirigami.FormData.label: i18n("Brightness:")
                    visible: advancedVisible(["brightness"])
                    from: -100
                    to: 100
                    stepSize: 5
                    enabled: imageEnhanceCheck.checked
                    textFromValue: function(value) { return value + "%"; }
                    valueFromText: function(text) { return parseInt(text, 10) || 0; }
                }

                QtControls2.SpinBox {
                    id: enhanceContrastSpin

                    Kirigami.FormData.label: i18n("Contrast:")
                    visible: advancedVisible(["contrast"])
                    from: -100
                    to: 100
                    stepSize: 5
                    enabled: imageEnhanceCheck.checked
                    textFromValue: function(value) { return value + "%"; }
                    valueFromText: function(text) { return parseInt(text, 10) || 0; }
                }

                QtControls2.SpinBox {
                    id: enhanceSaturationSpin

                    Kirigami.FormData.label: i18n("Saturation:")
                    visible: advancedVisible(["saturation"])
                    from: -100
                    to: 300
                    stepSize: 5
                    enabled: imageEnhanceCheck.checked
                    textFromValue: function(value) { return value + "%"; }
                    valueFromText: function(text) { return parseInt(text, 10) || 0; }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: imageEnhanceCheck.checked
                    text: i18n("0% means no change on each slider. Rendered client-side; the cached image on disk is not modified.")
                }

                QtControls2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: i18n("Images decode to screen size. Inactive crossfade layers are released, and settings preview writes are deferred.")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("On-screen overlay")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: attributionCheck

                    Kirigami.FormData.label: i18n("Attribution:")
                    visible: advancedVisible(["attribution"])
                    text: i18n("Show overlay on desktop")
                }

                QtControls2.ComboBox {
                    id: attributionCornerCombo

                    Kirigami.FormData.label: i18n("Attribution corner:")
                    visible: advancedVisible(["attribution", "corner"])
                    textRole: "label"
                    valueRole: "value"
                    enabled: attributionCheck.checked
                    model: [{
                        "label": i18n("Bottom left"),
                        "value": "bottom-left"
                    }, {
                        "label": i18n("Bottom right"),
                        "value": "bottom-right"
                    }, {
                        "label": i18n("Top left"),
                        "value": "top-left"
                    }, {
                        "label": i18n("Top right"),
                        "value": "top-right"
                    }]
                }

                QtControls2.SpinBox {
                    id: attributionHideSpin

                    Kirigami.FormData.label: i18n("Auto-hide (sec):")
                    visible: advancedVisible(["auto", "hide", "sec"])
                    from: 0
                    to: 120
                    enabled: attributionCheck.checked
                }

                QtControls2.SpinBox {
                    id: attributionScaleSpin

                    Kirigami.FormData.label: i18n("Font scale (%):")
                    visible: advancedVisible(["font", "scale"])
                    from: 70
                    to: 150
                    enabled: attributionCheck.checked
                }

                QtControls2.CheckBox {
                    id: statusBannerCheck

                    Kirigami.FormData.label: i18n("Desktop banner:")
                    visible: advancedVisible(["desktop", "banner"])
                    text: i18n("Show status messages on the wallpaper")
                }
            }

        }

        // Desktop
        QtControls2.ScrollView {
            id: desktopScroll

            contentWidth: availableWidth
            clip: true

            Kirigami.FormLayout {
                id: desktopForm

                width: desktopScroll.availableWidth
                twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Lock screen")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: lockScreenCheck

                    Kirigami.FormData.label: i18n("Lock screen:")
                    visible: advancedVisible(["lock", "screen"])
                    text: i18n("Copy the current wallpaper to the lock screen")
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: lockScreenCheck.checked
                    text: i18n("One screen with this enabled feeds the lock wallpaper for every monitor. Screens without it still repair a blank lock page from the shared copy. Ken Burns, enhance, and parallax stay on the desktop only. Prefer disk cache (and optional original download) for a full-resolution lock image.")
                }

                QtControls2.Label {
                    id: lockScreenStatusLabel
                    Kirigami.FormData.label: i18n("Lock sync status:")
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.8
                    visible: lockScreenCheck.checked && advancedVisible(["lock", "screen", "status"])
                    text: {
                        if (!liveWallpaper)
                            return i18n("Apply Wallhaven as the wallpaper type to see sync status.");
                        if (!liveWallpaper.lockScreenLastSyncAt)
                            return i18n("Not synced yet this session.");
                        var ok = liveWallpaper.lockScreenLastSyncOk;
                        var when = liveWallpaper.lockScreenLastSyncAt;
                        var path = liveWallpaper.lockScreenLastSyncPath || "";
                        return ok
                            ? i18n("Last sync OK at %1 — %2", when, path)
                            : i18n("Last sync failed at %1", when);
                    }
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Panel & theme colors")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: panelTintCheck

                    Kirigami.FormData.label: i18n("Panel tint hint:")
                    visible: advancedVisible(["panel", "tint", "hint"])
                    text: i18n("Write dominant color JSON for external theming tools")
                }

                QtControls2.SpinBox {
                    id: panelBlurStrengthSpin

                    Kirigami.FormData.label: i18n("Panel blur hint (%):")
                    visible: advancedVisible(["panel", "blur", "hint"])
                    from: 0
                    to: 100
                    enabled: panelTintCheck.checked
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: panelTintCheck.checked
                    text: i18n("Blur strength is stored in the panel tint JSON for external tools; Plasma panel blur itself is configured in System Settings.")
                }

                QtControls2.CheckBox {
                    id: autoPanelAccentCheck

                    Kirigami.FormData.label: i18n("Auto panel accent:")
                    visible: advancedVisible(["auto", "panel", "accent"])
                    text: i18n("Apply accent color via plasma-apply-colors when available")
                }

                QtControls2.CheckBox {
                    id: systemThemeSyncCheck

                    Kirigami.FormData.label: i18n("System theme sync:")
                    visible: advancedVisible(["system", "theme", "sync"])
                    text: i18n("Also push the wallpaper accent to GTK apps and kdeglobals")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Notifications")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: notifyRefreshCheck

                    Kirigami.FormData.label: i18n("On refresh:")
                    visible: advancedVisible(["refresh"])
                    text: i18n("System notification when wallpaper changes")
                }

                QtControls2.CheckBox {
                    id: notifyErrorCheck

                    Kirigami.FormData.label: i18n("On errors:")
                    visible: advancedVisible(["errors"])
                    text: i18n("System notification for errors and warnings")
                }

                QtControls2.CheckBox {
                    id: notifyActionsCheck

                    Kirigami.FormData.label: i18n("Notification actions:")
                    visible: advancedVisible(["notify", "actions", "next", "pause"])
                    text: i18n("Add Next / Pause / Open actions on notifications")
                }

                QtControls2.CheckBox {
                    id: achievementsCheck

                    Kirigami.FormData.label: i18n("Milestone toasts:")
                    visible: advancedVisible(["milestone", "toasts"])
                    text: i18n("Notify on view-count milestones and daily streaks")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Multiple monitors")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: syncAdvanceCheck

                    Kirigami.FormData.label: i18n("Sync advance:")
                    visible: advancedVisible(["sync", "advance"])
                    text: i18n("Advance all monitors in the same group together")
                }

                QtControls2.TextField {
                    id: syncGroupField

                    Kirigami.FormData.label: i18n("Sync group:")
                    visible: advancedVisible(["sync", "group"])
                    placeholderText: i18n("default")
                    enabled: syncAdvanceCheck.checked
                }

                QtControls2.CheckBox {
                    id: syncProfilesCheck

                    Kirigami.FormData.label: i18n("Sync profiles:")
                    visible: advancedVisible(["sync", "profiles"])
                    text: i18n("Remember search settings per sync group")
                    enabled: syncAdvanceCheck.checked
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Save profile:")
                    visible: advancedVisible(["save", "profile"])
                    text: i18n("Save search profile for this sync group")
                    enabled: liveWallpaper !== null && syncProfilesCheck.checked
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.saveSyncProfileForCurrentGroup)
                            liveWallpaper.saveSyncProfileForCurrentGroup();
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("This screen:")
                    visible: advancedVisible(["screen"])
                    text: i18n("Use this screen’s name as sync group")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.useScreenNameAsSyncGroup)
                            liveWallpaper.useScreenNameAsSyncGroup();
                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("This screen search:")
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    visible: advancedVisible(["sync", "search", "monitor"])
                    text: {
                        var screen = liveWallpaper ? (liveWallpaper.diskCacheNamespace || "") : "";
                        var group = syncGroupField.text || "default";
                        var search = (searchTextField.text || "").trim() || i18n("(empty)");
                        return screen
                            ? i18n("Screen %1 · group %2 · “%3”", screen, group, search)
                            : i18n("Group %1 · “%2”", group, search);
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Copy search:")
                    visible: advancedVisible(["copy", "search", "monitors"])
                    text: i18n("Copy this search to other screens")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.copySearchToOtherScreens)
                            liveWallpaper.copySearchToOtherScreens();
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Monitor map:")
                    visible: advancedVisible(["monitor", "map", "sync"])
                    text: i18n("Refresh monitor sync map")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.refreshMonitorTrustMap)
                            liveWallpaper.refreshMonitorTrustMap();
                    }
                }

                QtControls2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.85
                    visible: advancedVisible(["monitor", "map", "sync"])
                        && !!(liveWallpaper && liveWallpaper.monitorTrustMapText)
                    text: liveWallpaper ? (liveWallpaper.monitorTrustMapText || "") : ""
                }

                QtControls2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: i18n("Per-monitor profiles: open wallpaper settings on each screen, set a unique sync group (or use the button above), save a profile, and enable sync profiles. Same group advances together; different groups keep separate searches.")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Control & shortcuts")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: controlBusCheck

                    Kirigami.FormData.label: i18n("Control bus:")
                    visible: advancedVisible(["control", "bus"])
                    text: i18n("Accept commands from plasmoid/CLI")
                }

                QtControls2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: i18n("Use tools/wallhaven-ctl.sh, D-Bus (tools/wallhaven-dbus.py), or the Wallhaven Control plasmoid.")
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("Keyboard shortcuts:")
                    visible: advancedVisible(["keyboard", "shortcuts"])
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: i18n("Install Meta+Ctrl+Alt+arrow global shortcuts with: ./dev-helper.sh install-shortcuts")
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: i18n("Swipe the panel widget thumbnail left/right (or use its menu) to like/dislike the current wallpaper's tags.")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Variety")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: varietyCheck

                    Kirigami.FormData.label: i18n("Variety metadata:")
                    visible: advancedVisible(["variety", "metadata"])
                    text: i18n("Write current wallpaper JSON for external tools")
                }

                QtControls2.TextField {
                    id: varietyFolderField

                    Kirigami.FormData.label: i18n("Variety folder:")
                    visible: advancedVisible(["variety", "folder"])
                    placeholderText: i18n("Optional path for Variety integration")
                }

                QtControls2.CheckBox {
                    id: varietySymlinkCheck

                    Kirigami.FormData.label: i18n("Variety symlink:")
                    visible: advancedVisible(["variety", "symlink"])
                    text: i18n("Symlink cached wallpaper as wallhaven-current.jpg")
                    enabled: varietyFolderField.text !== ""
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Variety bridge:")
                    visible: advancedVisible(["variety", "bridge"])
                    text: i18n("Preview Variety search")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.previewVarietySearch) {
                            liveWallpaper.previewVarietySearch(function(search) {
                                root.varietyPreviewSearch = search || i18n("(none found)");
                            });
                        }
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    text: i18n("Apply Variety search to Wallhaven")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.applyVarietySearch)
                            liveWallpaper.applyVarietySearch();

                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("Variety preview:")
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: root.varietyPreviewSearch !== ""
                    text: root.varietyPreviewSearch.indexOf("(") === 0
                        ? root.varietyPreviewSearch
                        : i18n("Would apply search: %1", root.varietyPreviewSearch)
                }

                QtControls2.CheckBox {
                    id: varietyWatchCheck

                    Kirigami.FormData.label: i18n("Variety watch:")
                    visible: advancedVisible(["variety", "watch"])
                    text: i18n("Watch Variety config for changes")
                    enabled: liveWallpaper !== null && root.dbusServiceOnline
                }
            }

        }

        // Storage
        QtControls2.ScrollView {
            id: storageScroll

            contentWidth: availableWidth
            clip: true

            Kirigami.FormLayout {
                id: storageForm

                width: storageScroll.availableWidth
                twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Wallhaven account")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.TextField {
                    id: apiKeyField

                    Kirigami.FormData.label: i18n("API key:")
                    visible: rowVisible(["api", "key"])
                    placeholderText: i18n("Optional; required for NSFW and favorites")
                    echoMode: TextInput.Password
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.75
                    visible: rowVisible(["api", "key"])
                    text: liveWallpaper && liveWallpaper.apiKeyDisplayHint
                        ? liveWallpaper.apiKeyDisplayHint
                        : i18n("No live wallpaper binding for key status.")
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Validate key:")
                    visible: !root.uiSimple && rowVisible(["validate", "key"])
                    text: apiKeyValidator.checking ? i18n("Checking…") : i18n("Test API key")
                    enabled: root.effectiveApiKey !== "" && !apiKeyValidator.checking
                    onClicked: apiKeyValidator.validate()
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Clear key:")
                    visible: rowVisible(["api", "key", "clear"])
                    text: i18n("Clear API key")
                    enabled: apiKeyField.text !== "" || (liveWallpaper && liveWallpaper.clearApiKey)
                    onClicked: {
                        apiKeyField.text = "";
                        // The wallpaper stops loading the key from KWallet too;
                        // keep this dialog's checkbox from turning that back on.
                        kwalletCheck.checked = false;
                        if (liveWallpaper && liveWallpaper.clearApiKey)
                            liveWallpaper.clearApiKey(false);
                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: apiKeyValidator.statusText !== ""
                    text: apiKeyValidator.statusText
                }

                QtControls2.CheckBox {
                    id: kwalletCheck

                    Kirigami.FormData.label: i18n("KWallet:")
                    text: i18n("Load API key from KWallet on startup (recommended)")
                    visible: !root.uiSimple && rowVisible(["kwallet", "wallet", "api", "key", "secret", "security"])
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Save to KWallet:")
                    text: i18n("Save current API key to KWallet")
                    visible: !root.uiSimple && rowVisible(["kwallet", "wallet", "api", "key", "secret", "security"])
                    enabled: liveWallpaper !== null && apiKeyField.text.trim() !== ""
                    onClicked: {
                        if (!liveWallpaper || !liveWallpaper.saveApiKeyToKWallet)
                            return ;

                        liveWallpaper.saveApiKeyToKWallet(apiKeyField.text.trim(), function(ok) {
                            // The dialog may be gone by the time KWallet answers.
                            if (!ok || !apiKeyField)
                                return ;

                            // Now held by the wallet only: do not let Apply
                            // write it back into the settings file.
                            apiKeyField.text = "";
                            kwalletCheck.checked = true;
                        });
                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: rowVisible(["kwallet", "wallet", "api", "key", "secret"])
                    text: i18n("Moves the key into KWallet (folder org.robertsm.wallhaven, entry apikey) and removes it from the wallpaper settings file.")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Disk cache")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: diskCacheCheck

                    Kirigami.FormData.label: i18n("Disk cache:")
                    visible: advancedVisible(["disk", "cache"])
                    text: i18n("Cache recent wallpapers locally; oldest unused are replaced")
                }

                QtControls2.SpinBox {
                    id: diskCacheSlotsSpin

                    Kirigami.FormData.label: i18n("Max cache slots:")
                    visible: advancedVisible(["max", "cache", "slots"])
                    from: 5
                    to: 200
                    enabled: diskCacheCheck.checked
                }

                QtControls2.SpinBox {
                    id: diskCacheMaxMbSpin

                    Kirigami.FormData.label: i18n("Max cache size (MB):")
                    visible: advancedVisible(["max", "cache", "mb", "quota", "size"])
                    from: 0
                    to: 10240
                    enabled: diskCacheCheck.checked
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: diskCacheMaxMbSpin.visible
                    text: i18n("0 = no size limit (slot limit still applies). Unpinned oldest entries are pruned first.")
                }

                QtControls2.CheckBox {
                    id: cacheDownloadOriginalCheck

                    Kirigami.FormData.label: i18n("Cache original file:")
                    visible: advancedVisible(["cache", "original", "file"])
                    text: i18n("Download the full-resolution file from Wallhaven (requires curl)")
                    enabled: diskCacheCheck.checked
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("Per-monitor cache:")
                    visible: advancedVisible(["per", "monitor", "cache"])
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: liveWallpaper
                        ? i18n("Each screen keeps its own cache files (namespace %1). People/NSFW filters apply per monitor.", liveWallpaper.diskCacheNamespace || "default")
                        : i18n("Each monitor keeps separate cache files so filters on one screen do not leak wallpapers to another.")
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("Cache status:")
                    visible: advancedVisible(["cache", "status"])
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: liveWallpaper ? i18n("%1 cached wallpaper(s)", liveWallpaper.diskCacheEntryCount) : i18n("Apply Wallhaven as the wallpaper type to see cache stats.")
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Clear cache:")
                    visible: advancedVisible(["clear", "cache"])
                    text: i18n("Clear disk cache")
                    enabled: liveWallpaper !== null && diskCacheCheck.checked
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.clearDiskCache) {
                            liveWallpaper.clearDiskCache();
                            root.refreshCacheModel();
                        }
                    }
                }

                QtControls2.SpinBox {
                    id: preloadCountSpin

                    Kirigami.FormData.label: i18n("Preload count:")
                    visible: advancedVisible(["preload", "count"])
                    from: 0
                    to: 4
                    enabled: adaptivePreloadCheck.checked
                }

                QtControls2.CheckBox {
                    id: adaptivePreloadCheck

                    Kirigami.FormData.label: i18n("Adaptive preload:")
                    visible: advancedVisible(["adaptive", "preload"])
                    text: i18n("Reduce preloads when offline or metered")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Offline & trips")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: offlineCacheCheck

                    Kirigami.FormData.label: i18n("Offline fallback:")
                    visible: advancedVisible(["offline", "fallback"])
                    text: i18n("Show cached wallpapers when the network fails")
                    enabled: diskCacheCheck.checked
                }

                QtControls2.CheckBox {
                    id: offlineOnlyCheck

                    Kirigami.FormData.label: i18n("Offline only:")
                    visible: advancedVisible(["offline", "only"])
                    text: i18n("Never use the network; cycle cached wallpapers only")
                    enabled: diskCacheCheck.checked
                }

                QtControls2.CheckBox {
                    id: meteredCacheCheck

                    Kirigami.FormData.label: i18n("Metered network:")
                    visible: advancedVisible(["metered", "network"])
                    text: i18n("Use cache only on cellular connections")
                    enabled: diskCacheCheck.checked
                }

                QtControls2.CheckBox {
                    id: smartOfflineCheck
                    Kirigami.FormData.label: i18n("Smart offline:")
                    text: i18n("Prefer pinned / higher-resolution cache entries when offline or in playlist mode")
                    visible: (browseModeCombo.currentValue === "playlist" || offlineOnlyCheck.checked || root.uiSimple === false)
                        && rowVisible(["smart", "offline", "playlist", "cache"])
                }

                QtControls2.CheckBox {
                    id: smartOfflineDayCheck
                    Kirigami.FormData.label: i18n("Day-aware offline:")
                    text: i18n("Bias cached picks using day/night search words and stored cache tags")
                    visible: smartOfflineCheck.visible && smartOfflineCheck.checked
                        && rowVisible(["smart", "offline", "day", "night", "playlist", "cache"])
                    enabled: smartOfflineCheck.checked
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Trip mode:")
                    visible: rowVisible(["trip", "offline", "travel"])
                    text: i18n("Trip mode 24h (warm + cache only)")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.enterTripModeWithWarm)
                            liveWallpaper.enterTripModeWithWarm(24, cacheWarmCountSpin.value);
                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.75
                    visible: rowVisible(["trip", "offline", "travel"])
                    text: {
                        if (!liveWallpaper)
                            return "";
                        var count = liveWallpaper.diskCacheEntryCount || 0;
                        var target = cacheWarmCountSpin.value || 0;
                        var pct = target > 0 ? Math.min(100, Math.round((count / target) * 100)) : (count > 0 ? 100 : 0);
                        return i18n("Current cache fill for trip target: %1%", pct);
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    visible: rowVisible(["trip", "offline", "travel"])
                    text: i18n("End trip mode")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.clearTripMode)
                            liveWallpaper.clearTripMode(true);
                    }
                }

                QtControls2.SpinBox {
                    id: cacheWarmCountSpin

                    Kirigami.FormData.label: i18n("Warm cache count:")
                    visible: advancedVisible(["warm", "cache", "prefetch"])
                    from: 1
                    to: 48
                    enabled: diskCacheCheck.checked
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Warm cache:")
                    visible: advancedVisible(["warm", "cache"])
                    text: i18n("Download matching wallpapers into cache now")
                    enabled: liveWallpaper !== null && diskCacheCheck.checked
                        && !(liveWallpaper && liveWallpaper._warmActive)
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.warmDiskCache)
                            liveWallpaper.warmDiskCache(cacheWarmCountSpin.value);
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    visible: advancedVisible(["warm", "cache", "cancel"])
                    text: i18n("Cancel cache warm")
                    enabled: liveWallpaper !== null && !!(liveWallpaper && liveWallpaper._warmActive)
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.cancelWarmCache)
                            liveWallpaper.cancelWarmCache();
                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("Warm progress:")
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    visible: advancedVisible(["warm", "cache", "progress"])
                        && !!(liveWallpaper && liveWallpaper._warmActive)
                    text: liveWallpaper
                        ? i18n("Warming… %1 / %2", liveWallpaper._warmDone || 0, liveWallpaper._warmTarget || 0)
                        : ""
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("Trip cache fill:")
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.8
                    visible: advancedVisible(["trip", "cache", "fill"])
                    text: {
                        if (!liveWallpaper)
                            return i18n("Open wallpaper settings on a desktop to see cache fill.");
                        var count = liveWallpaper.diskCacheEntryCount || 0;
                        var target = cacheWarmCountSpin.value || 0;
                        var pct = target > 0 ? Math.min(100, Math.round((count / target) * 100)) : (count > 0 ? 100 : 0);
                        return i18n("Cache fill toward trip target: %1% (%2 / %3)", pct, count, target);
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Prune cache:")
                    visible: advancedVisible(["prune", "cache"])
                    text: i18n("Prune unpinned entries over slot limit")
                    enabled: liveWallpaper !== null && diskCacheCheck.checked
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.pruneUnpinnedCache)
                            liveWallpaper.pruneUnpinnedCache(diskCacheSlotsSpin.value);
                    }
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Upscaling")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.CheckBox {
                    id: upscaleCheck

                    Kirigami.FormData.label: i18n("Upscale low-res:")
                    visible: advancedVisible(["upscale", "low", "res"])
                    text: i18n("Use an external AI upscaler for wallpapers smaller than your screen, if installed")
                    enabled: diskCacheCheck.checked
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: upscaleCheck.checked
                    text: i18n("Requires the D-Bus service and realesrgan-ncnn-vulkan on your PATH, and disk cache enabled above. Falls back to plain scaling when either is missing.")
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("Upscaler status:")
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: upscaleCheck.checked
                    text: {
                        if (liveWallpaper === null)
                            return i18n("Apply Wallhaven as the wallpaper type to check.");
                        if (!root.dbusServiceOnline)
                            return i18n("D-Bus service offline; can't check.");
                        if (!root.upscalerStatusKnown)
                            return i18n("Checking…");
                        return root.upscalerAvailable
                            ? i18n("realesrgan-ncnn-vulkan detected.")
                            : i18n("Not found on PATH; using plain scaling. Install: github.com/xinntao/Real-ESRGAN/releases");
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Re-upscale:")
                    visible: advancedVisible(["re", "upscale"])
                    text: i18n("Re-upscale cached wallpapers")
                    enabled: liveWallpaper !== null && upscaleCheck.checked && diskCacheCheck.checked
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.reupscaleCachedWallpapers)
                            liveWallpaper.reupscaleCachedWallpapers();
                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: upscaleCheck.checked
                    text: i18n("Applies the upscaler to wallpapers already in the disk cache whose native resolution falls short of your screen. Cache entries saved before this setting existed have no recorded resolution and are skipped; they'll be covered next time they're re-cached.")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Cache manager")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Refresh cache list:")
                    visible: advancedVisible(["refresh", "cache", "list"])
                    text: i18n("Refresh cached wallpapers")
                    onClicked: root.refreshCacheModel()
                }

                QtControls2.TextField {
                    id: cacheBrowserFilterField
                    Kirigami.FormData.label: i18n("Filter cache:")
                    placeholderText: i18n("id, tag, category…")
                    visible: advancedVisible(["cache", "filter", "tag"])
                    text: root.cacheBrowserFilter
                    onTextChanged: {
                        root.cacheBrowserFilter = text;
                        root.refreshCacheModel();
                    }
                }

                QtControls2.CheckBox {
                    id: cacheBrowserPinnedCheck
                    Kirigami.FormData.label: i18n("Pinned only:")
                    text: i18n("Show pinned cache entries only")
                    visible: advancedVisible(["cache", "pinned", "filter"])
                    checked: root.cacheBrowserPinnedOnly
                    onCheckedChanged: {
                        root.cacheBrowserPinnedOnly = checked;
                        root.refreshCacheModel();
                    }
                }

                ListView {
                    id: cacheList

                    Kirigami.FormData.label: i18n("Cached:")
                    Layout.preferredWidth: parent.width
                    Layout.preferredHeight: Math.min(240, cacheModel.count * 52)
                    clip: true
                    model: cacheModel

                    delegate: RowLayout {
                        width: cacheList.width
                        spacing: Kirigami.Units.smallSpacing

                        Image {
                            Layout.preferredWidth: 64
                            Layout.preferredHeight: 40
                            fillMode: Image.PreserveAspectCrop
                            source: model.thumbUrl
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            QtControls2.Label {
                                Layout.fillWidth: true
                                text: "#" + model.id + (model.pinned ? " ★" : "")
                                    + (model.category ? (" · " + model.category) : "")
                            }
                            QtControls2.TextField {
                                Layout.fillWidth: true
                                text: model.tags || ""
                                placeholderText: i18n("tags")
                                font.pointSize: 8
                                onEditingFinished: {
                                    if (liveWallpaper && liveWallpaper.setCacheEntryTags)
                                        liveWallpaper.setCacheEntryTags(model.id, text);
                                }
                            }
                        }

                        QtControls2.Button {
                            text: model.pinned ? i18n("Unpin") : i18n("Pin")
                            onClicked: {
                                if (!liveWallpaper)
                                    return ;

                                if (model.pinned)
                                    liveWallpaper.unpinCacheId(model.id);
                                else
                                    liveWallpaper.pinCacheId(model.id);
                                root.refreshCacheModel();
                            }
                        }

                        QtControls2.Button {
                            text: i18n("Evict")
                            enabled: !model.pinned && liveWallpaper !== null
                            onClicked: {
                                liveWallpaper.evictCacheId(model.id);
                                root.refreshCacheModel();
                            }
                        }

                    }

                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Network")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.SpinBox {
                    id: requestTimeoutSpin

                    Kirigami.FormData.label: i18n("Request timeout (sec):")
                    visible: advancedVisible(["request", "timeout", "sec"])
                    from: 5
                    to: 120
                }

                QtControls2.SpinBox {
                    id: retryDelaySpin

                    Kirigami.FormData.label: i18n("Retry delay (sec):")
                    visible: advancedVisible(["retry", "delay", "sec"])
                    from: 1
                    to: 300
                }

                QtControls2.SpinBox {
                    id: retryAttemptsSpin

                    Kirigami.FormData.label: i18n("Max retry attempts:")
                    visible: advancedVisible(["max", "retry", "attempts"])
                    from: 1
                    to: 20
                }

                QtControls2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: !root.uiSimple
                    text: i18n("Timeout is per request. Retries use the delay with exponential backoff, up to the max attempts.")
                }
            }

        }

        // Maintenance
        QtControls2.ScrollView {
            id: maintenanceScroll

            contentWidth: availableWidth
            clip: true

            Kirigami.FormLayout {
                id: maintenanceForm

                width: maintenanceScroll.availableWidth
                twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Quick profiles")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Laptop mode:")
                    visible: advancedVisible(["laptop", "mode"])
                    text: i18n("Apply laptop power-saving preset")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.applyLaptopMode)
                            liveWallpaper.applyLaptopMode();
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Desktop mode:")
                    visible: advancedVisible(["desktop", "mode", "profile"])
                    text: i18n("Apply desktop quality preset")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.applyDesktopMode)
                            liveWallpaper.applyDesktopMode();
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Offline mode:")
                    visible: advancedVisible(["offline", "mode", "profile"])
                    text: i18n("Apply offline / cache-only preset")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.applyOfflineMode)
                            liveWallpaper.applyOfflineMode();
                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    text: i18n("Laptop mode enables metered-cache-only, battery pause, idle pause, and turns off Ken Burns / parallax / upscale / original downloads.")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("History & undo")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Undo settings:")
                    visible: rowVisible(["undo", "settings"])
                    text: i18n("Undo last settings change")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.undoLastSettingsChange)
                            liveWallpaper.undoLastSettingsChange();
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Refresh history:")
                    visible: advancedVisible(["refresh", "history"])
                    text: i18n("Refresh history gallery")
                    onClicked: root.refreshHistoryModel()
                }

                ColumnLayout {
                    Kirigami.FormData.label: i18n("Recent:")
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    QtControls2.Label {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        opacity: 0.7
                        visible: historyModel.count === 0
                        text: liveWallpaper === null
                            ? i18n("Apply Wallhaven as the wallpaper type to see recent wallpapers.")
                            : i18n("No recent wallpapers yet. They appear here as the slideshow advances.")
                    }

                    Flow {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.smallSpacing
                        visible: historyModel.count > 0

                        Repeater {
                            model: historyModel

                            delegate: Item {
                                width: 88
                                height: 56

                                MouseArea {
                                    anchors.fill: parent
                                    onClicked: {
                                        if (liveWallpaper && liveWallpaper.showHistoryWallpaper)
                                            liveWallpaper.showHistoryWallpaper(model.id);

                                    }
                                }

                                Image {
                                    anchors.fill: parent
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    source: model.thumbUrl
                                }

                            }

                        }

                    }

                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Clear history:")
                    visible: advancedVisible(["clear", "history"])
                    text: i18n("Clear wallpaper history")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.clearWallpaperHistory) {
                            liveWallpaper.clearWallpaperHistory();
                            root.refreshHistoryModel();
                        }
                    }
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Backup")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Export:")
                    visible: advancedVisible(["export"])
                    text: i18n("Copy settings to clipboard")
                    onClicked: root.exportSettingsToClipboard()
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Export file:")
                    visible: advancedVisible(["export", "file"])
                    text: i18n("Save settings to file…")
                    enabled: liveWallpaper !== null
                    onClicked: exportSettingsDialog.open()
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Import:")
                    visible: advancedVisible(["import"])
                    text: i18n("Import settings from file…")
                    onClicked: importSettingsDialog.open()
                }

                QtControls2.CheckBox {
                    id: scrubSecretsCheck

                    Kirigami.FormData.label: i18n("Export privacy:")
                    visible: !root.uiSimple && rowVisible(["scrub", "secret", "export", "privacy", "api"])
                    text: i18n("Omit API key from settings / bug-report exports (recommended)")
                }

                Kirigami.Separator {
                    Kirigami.FormData.label: i18n("Diagnostics")
                    Kirigami.FormData.isSection: true
                    visible: root.settingsFilter === ""
                }

                QtControls2.Label {
                    Kirigami.FormData.label: i18n("API health:")
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    visible: advancedVisible(["api", "health", "rate", "limit", "status"])
                    text: liveWallpaper && liveWallpaper.apiHealthSummary
                        ? liveWallpaper.apiHealthSummary
                        : i18n("Open settings while Wallhaven is the active wallpaper to see live API health.")
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    visible: advancedVisible(["api", "health", "offline", "outage"])
                        && liveWallpaper
                        && liveWallpaper._apiOutageOffline
                    text: i18n("Resume online search")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.clearApiOutageOffline)
                            liveWallpaper.clearApiOutageOffline(true);
                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    visible: advancedVisible(["api", "health", "offline", "outage"])
                        && liveWallpaper
                        && !liveWallpaper._apiOutageOffline
                    text: i18n("Use cache until Wallhaven recovers")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.enterApiOutageOffline)
                            liveWallpaper.enterApiOutageOffline(0);
                    }
                }

                QtControls2.Label {
                    Kirigami.FormData.label: " "
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    opacity: 0.7
                    visible: advancedVisible(["api", "health", "rate", "limit"])
                        && liveWallpaper && liveWallpaper.apiHealth
                        && liveWallpaper.apiHealth.rateLimitCount > 0
                    text: liveWallpaper && liveWallpaper.apiHealth
                        ? i18n("Rate-limit hits this session: %1. Last at %2.",
                               liveWallpaper.apiHealth.rateLimitCount,
                               liveWallpaper.apiHealth.lastRateLimitAt || "—")
                        : ""
                }

                QtControls2.CheckBox {
                    id: debugLogCheck

                    Kirigami.FormData.label: i18n("Debug log:")
                    text: i18n("Write debug events to cache log file")
                    visible: advancedVisible(["debug", "log", "diagnostics"])
                }

                QtControls2.Button {
                    Kirigami.FormData.label: " "
                    visible: advancedVisible(["debug", "log"])
                    text: i18n("Show recent log lines")
                    enabled: liveWallpaper !== null && debugLogCheck.checked
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.showDebugLogTail)
                            liveWallpaper.showDebugLogTail();

                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Debug info:")
                    visible: advancedVisible(["debug", "info"])
                    text: i18n("Copy debug info")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.copyDebugInfo)
                            liveWallpaper.copyDebugInfo();

                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("GitHub issue:")
                    visible: advancedVisible(["github", "issue"])
                    text: i18n("Copy GitHub issue template")
                    enabled: liveWallpaper !== null
                    onClicked: {
                        if (liveWallpaper && liveWallpaper.copyGithubIssue)
                            liveWallpaper.copyGithubIssue();

                    }
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Bug report file:")
                    visible: advancedVisible(["bug", "report", "file"])
                    text: i18n("Export bug report JSON…")
                    enabled: liveWallpaper !== null
                    onClicked: bugReportExportDialog.open()
                }

                QtControls2.Button {
                    Kirigami.FormData.label: i18n("Setup wizard:")
                    visible: advancedVisible(["setup", "wizard"])
                    text: i18n("Show setup wizard again")
                    onClicked: root.resetSetupWizard()
                }
            }

        }

    }

    FolderDialog {
        id: localFolderDialog
        title: i18n("Choose local wallpaper folder")
        onAccepted: {
            var u = String(selectedFolder || "");
            if (u.indexOf("file://") === 0)
                u = decodeURIComponent(u.substring(7));
            if (u)
                localFolderField.text = u;
        }
    }

    FileDialog {
        id: importSettingsDialog

        title: i18n("Import Wallhaven Settings")
        nameFilters: [i18n("JSON files (*.json)")]
        fileMode: FileDialog.OpenFile
        onAccepted: settingsImportLoader.load(selectedFile)
    }

    FileDialog {
        id: exportSettingsDialog

        title: i18n("Export Wallhaven Settings")
        nameFilters: [i18n("JSON files (*.json)")]
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        onAccepted: {
            if (liveWallpaper && liveWallpaper.exportSettingsToFile) {
                liveWallpaper.exportSettingsToFile(selectedFile);
                importExportStatus.text = i18n("Settings exported to file.");
            }
        }
    }

    FileDialog {
        id: bugReportExportDialog

        title: i18n("Export Wallhaven Bug Report")
        nameFilters: [i18n("JSON files (*.json)")]
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        onAccepted: {
            if (liveWallpaper && liveWallpaper.exportDebugBundleToFile) {
                liveWallpaper.exportDebugBundleToFile(selectedFile);
            }
        }
    }

    QtObject {
        id: settingsImportLoader

        function localPathFromUrl(fileUrl) {
            var path = String(fileUrl || "");
            if (path.indexOf("file://") === 0) {
                path = path.substring(7);
            }
            return decodeURIComponent(path);
        }

        function load(fileUrl) {
            if (liveWallpaper && liveWallpaper.importSettingsFromFile) {
                liveWallpaper.importSettingsFromFile(localPathFromUrl(fileUrl));
                importExportStatus.text = i18n("Importing settings…");
                return;
            }
            importExportStatus.text = i18n("Apply Wallhaven as the wallpaper type to import settings.");
        }

    }

    Connections {
        target: liveWallpaper
        enabled: liveWallpaper !== null
        ignoreUnknownSignals: true

        function onWallpaperHistoryEntriesChanged() {
            root.refreshHistoryModel();
        }

        function onDiskCacheEntryCountChanged() {
            root.refreshCacheModel();
        }
    }

    // A Connections block on wallpaperConfiguration used to sit here. Its
    // per-key handlers (onPreviewImageChanged, …) never ran: Qt does not
    // connect them for capitalized KConfig keys. The thumbnail and history
    // already follow their bindings/timer; only the file preview needs a nudge,
    // because its path stays the same while the image behind it changes.
    onPreviewWallpaperIdChanged: {
        if (typeof filePreviewImage === "undefined" || !filePreviewImage)
            return ;

        filePreviewImage.source = "";
        filePreviewImage.source = Qt.binding(function() {
            return root.previewFileUrl;
        });
    }

}
