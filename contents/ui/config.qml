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
    property alias formLayout: wallpapersTab.sourceForm
    // Reached by the tab files as settings.<name>.
    // One tab needs these from another. Set by the Binding objects below: a tab
    // reading another tab directly while both load is a binding loop.
    property string browseModeSelected: ""
    property bool offlineOnlySelected: false
    property bool dayAwareOfflineSelected: false
    readonly property var searchTextField: wallpapersTab.searchTextField
    property alias apiKeyValidator: apiKeyValidator
    property alias bugReportExportDialog: bugReportExportDialog
    property alias cacheModel: cacheModel
    property alias collectionsLoader: collectionsLoader
    property alias exportSettingsDialog: exportSettingsDialog
    property alias historyModel: historyModel
    property alias importExportStatus: importExportStatus
    property alias importSettingsDialog: importSettingsDialog
    property alias localFolderDialog: localFolderDialog
    property alias searchValidator: searchValidator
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
        var typed = storageTab.apiKeyField.text.trim();
        if (typed)
            return typed;

        return liveWallpaper && liveWallpaper.effectiveApiKey ? liveWallpaper.effectiveApiKey : "";
    }
    readonly property real previewWidth: Math.min(420, Math.max(280, width > 0 ? Math.round(width * 0.55) : 360))
    readonly property real previewHeight: Math.round(previewWidth * 9 / 16)
    property alias cfg_SearchText: wallpapersTab.cfg_SearchText
    property alias cfg_ApiKey: storageTab.cfg_ApiKey
    property alias cfg_BrowseMode: wallpapersTab.cfg_BrowseMode
    property alias cfg_CollectionUser: wallpapersTab.cfg_CollectionUser
    property alias cfg_CollectionId: wallpapersTab.cfg_CollectionId
    property alias cfg_RandomInterval: slideshowTab.cfg_RandomInterval
    property alias cfg_SlideshowPaused: slideshowTab.cfg_SlideshowPaused
    property alias cfg_IntervalJitterPercent: slideshowTab.cfg_IntervalJitterPercent
    property alias cfg_DayIntervalMin: slideshowTab.cfg_DayIntervalMin
    property alias cfg_NightIntervalMin: slideshowTab.cfg_NightIntervalMin
    property alias cfg_CrossfadeMs: slideshowTab.cfg_CrossfadeMs
    property alias cfg_TransitionMode: slideshowTab.cfg_TransitionMode
    property alias cfg_ImageQuality: slideshowTab.cfg_ImageQuality
    property alias cfg_FileTypeFilter: filtersTab.cfg_FileTypeFilter
    property alias cfg_Sortings: wallpapersTab.cfg_Sortings
    property alias cfg_LocalSortings: wallpapersTab.cfg_LocalSortings
    property alias cfg_Order: wallpapersTab.cfg_Order
    property alias cfg_CategoryGeneral: filtersTab.cfg_CategoryGeneral
    property alias cfg_CategoryAnime: filtersTab.cfg_CategoryAnime
    property alias cfg_CategoryPeople: filtersTab.cfg_CategoryPeople
    property alias cfg_PuritySfw: filtersTab.cfg_PuritySfw
    property alias cfg_PuritySketchy: filtersTab.cfg_PuritySketchy
    property alias cfg_PurityNsfw: filtersTab.cfg_PurityNsfw
    property alias cfg_MinWidth: filtersTab.cfg_MinWidth
    property alias cfg_MinHeight: filtersTab.cfg_MinHeight
    property alias cfg_Ratio: filtersTab.cfg_Ratio
    property alias cfg_ColorFilter: filtersTab.cfg_ColorFilter
    property alias cfg_TopRange: wallpapersTab.cfg_TopRange
    property alias cfg_ExactResolutions: filtersTab.cfg_ExactResolutions
    property alias cfg_UseBlacklist: filtersTab.cfg_UseBlacklist
    property alias cfg_DedupEnabled: filtersTab.cfg_DedupEnabled
    property alias cfg_PreferSharpMatches: filtersTab.cfg_PreferSharpMatches
    property alias cfg_KenBurnsEnabled: slideshowTab.cfg_KenBurnsEnabled
    property alias cfg_KenBurnsSpeed: slideshowTab.cfg_KenBurnsSpeed
    property alias cfg_ImageEnhanceEnabled: slideshowTab.cfg_ImageEnhanceEnabled
    property alias cfg_EnhanceBrightness: slideshowTab.cfg_EnhanceBrightness
    property alias cfg_EnhanceContrast: slideshowTab.cfg_EnhanceContrast
    property alias cfg_EnhanceSaturation: slideshowTab.cfg_EnhanceSaturation
    property alias cfg_ShowAttribution: slideshowTab.cfg_ShowAttribution
    property alias cfg_AttributionCorner: slideshowTab.cfg_AttributionCorner
    property alias cfg_AttributionAutoHideSec: slideshowTab.cfg_AttributionAutoHideSec
    property alias cfg_AttributionFontScale: slideshowTab.cfg_AttributionFontScale
    property alias cfg_RequestTimeoutSec: maintenanceTab.cfg_RequestTimeoutSec
    property alias cfg_RetryDelaySec: maintenanceTab.cfg_RetryDelaySec
    property alias cfg_RetryAttempts: maintenanceTab.cfg_RetryAttempts
    property alias cfg_NotifyOnRefresh: desktopTab.cfg_NotifyOnRefresh
    property alias cfg_NotifyOnError: desktopTab.cfg_NotifyOnError
    property alias cfg_NotifyWithActions: desktopTab.cfg_NotifyWithActions
    property alias cfg_ShowStatusBanner: slideshowTab.cfg_ShowStatusBanner
    property alias cfg_DiskCacheEnabled: storageTab.cfg_DiskCacheEnabled
    property alias cfg_DiskCacheMaxSlots: storageTab.cfg_DiskCacheMaxSlots
    property alias cfg_DiskCacheMaxMb: storageTab.cfg_DiskCacheMaxMb
    property alias cfg_CacheWarmCount: storageTab.cfg_CacheWarmCount
    property alias cfg_OfflineCacheFallback: storageTab.cfg_OfflineCacheFallback
    property alias cfg_OfflineOnlyMode: storageTab.cfg_OfflineOnlyMode
    property alias cfg_OfflinePlaylistPinnedOnly: wallpapersTab.cfg_OfflinePlaylistPinnedOnly
    property alias cfg_MeteredCacheOnly: storageTab.cfg_MeteredCacheOnly
    property alias cfg_UpscaleEnabled: storageTab.cfg_UpscaleEnabled
    property alias cfg_CacheDownloadOriginal: storageTab.cfg_CacheDownloadOriginal
    property alias cfg_PauseOnIdleEnabled: slideshowTab.cfg_PauseOnIdleEnabled
    property alias cfg_IdlePauseMinutes: slideshowTab.cfg_IdlePauseMinutes
    property alias cfg_SyncProfilesEnabled: desktopTab.cfg_SyncProfilesEnabled
    property string cfg_SyncProfilesJson
    property alias cfg_PanelBlurStrength: maintenanceTab.cfg_PanelBlurStrength
    property string cfg_WallpaperHistoryJson
    property string cfg_TagBlocklistJson
    property string cfg_TagFavoritesJson
    property string cfg_CollectionRotationJson
    property string cfg_TimeCapsulesJson
    property string cfg_SearchPresetsJson
    property string cfg_SavedSearchesJson
    property string cfg_SearchHistoryJson
    property alias cfg_UseKWalletForApiKey: storageTab.cfg_UseKWalletForApiKey
    property alias cfg_SettingsUiMode: settingsUiModeCombo.currentValue
    property alias cfg_LocalFolderPath: wallpapersTab.cfg_LocalFolderPath
    property alias cfg_LocalFolderMaxDepth: wallpapersTab.cfg_LocalFolderMaxDepth
    property alias cfg_LocalFolderExclude: wallpapersTab.cfg_LocalFolderExclude
    property string cfg_LocalPlaylistsJson
    property alias cfg_ReducedMotion: slideshowTab.cfg_ReducedMotion
    property alias cfg_ScrubSecretsOnExport: maintenanceTab.cfg_ScrubSecretsOnExport
    property alias cfg_SmartOfflineEnabled: storageTab.cfg_SmartOfflineEnabled
    property alias cfg_SmartOfflineDayAware: storageTab.cfg_SmartOfflineDayAware
    property alias cfg_OfflineTagQuery: wallpapersTab.cfg_OfflineTagQuery
    property string cfg_TripModeUntilMs
    property string cfg_SettingsUndoJson
    property string cacheBrowserFilter: ""
    property bool cacheBrowserPinnedOnly: false
    property string presetBrowserFilter: ""
    property string collectionSearchQuery: ""
    property string collectionUrlFieldText: ""
    property string savedSearchNameFieldText: ""
    readonly property bool uiSimple: String(cfg_SettingsUiMode || "simple") !== "advanced"
    property alias cfg_ControlBusEnabled: desktopTab.cfg_ControlBusEnabled
    property alias cfg_SpanScreens: desktopTab.cfg_SpanScreens
    property alias cfg_LearnFromLikes: filtersTab.cfg_LearnFromLikes
    property alias cfg_WeightedSearchesEnabled: wallpapersTab.cfg_WeightedSearchesEnabled
    property alias cfg_WeightedSearches: wallpapersTab.cfg_WeightedSearches
    property alias cfg_SyncAdvanceEnabled: desktopTab.cfg_SyncAdvanceEnabled
    property alias cfg_SyncAdvanceGroup: desktopTab.cfg_SyncAdvanceGroup
    property alias cfg_VarietyMetadataEnabled: maintenanceTab.cfg_VarietyMetadataEnabled
    property alias cfg_TimeOfDayEnabled: wallpapersTab.cfg_TimeOfDayEnabled
    property alias cfg_DaySearch: wallpapersTab.cfg_DaySearch
    property alias cfg_NightSearch: wallpapersTab.cfg_NightSearch
    property alias cfg_ScheduleEnabled: wallpapersTab.cfg_ScheduleEnabled
    property alias cfg_WeekdaySearch: wallpapersTab.cfg_WeekdaySearch
    property alias cfg_WeekendSearch: wallpapersTab.cfg_WeekendSearch
    property alias cfg_CollectionRotationEnabled: wallpapersTab.cfg_CollectionRotationEnabled
    property alias cfg_SyncLockScreen: desktopTab.cfg_SyncLockScreen
    property alias cfg_PanelTintEnabled: maintenanceTab.cfg_PanelTintEnabled
    property alias cfg_ParallaxEnabled: slideshowTab.cfg_ParallaxEnabled
    property alias cfg_ParallaxStrength: slideshowTab.cfg_ParallaxStrength
    property alias cfg_VarietyFolderPath: maintenanceTab.cfg_VarietyFolderPath
    property alias cfg_VarietySymlinkEnabled: maintenanceTab.cfg_VarietySymlinkEnabled
    property alias cfg_VarietyWatchEnabled: maintenanceTab.cfg_VarietyWatchEnabled
    property alias cfg_SetupWizardCompleted: setupWizardCompletedFlag.value
    property alias cfg_WallpaperOfDayEnabled: wallpapersTab.cfg_WallpaperOfDayEnabled
    property alias cfg_FavoritesRefreshMin: wallpapersTab.cfg_FavoritesRefreshMin
    property alias cfg_DebugLogEnabled: maintenanceTab.cfg_DebugLogEnabled
    property alias cfg_AdaptivePreloadEnabled: storageTab.cfg_AdaptivePreloadEnabled
    property alias cfg_PreloadCount: storageTab.cfg_PreloadCount
    property alias cfg_AutoPanelAccentEnabled: desktopTab.cfg_AutoPanelAccentEnabled
    property alias cfg_PauseOnBatteryLow: slideshowTab.cfg_PauseOnBatteryLow
    property alias cfg_BatteryLowThreshold: slideshowTab.cfg_BatteryLowThreshold
    property alias cfg_PauseWhenInactive: slideshowTab.cfg_PauseWhenInactive
    property alias cfg_SmartColorFromWallpaper: filtersTab.cfg_SmartColorFromWallpaper
    property alias cfg_MusicReactiveEnabled: slideshowTab.cfg_MusicReactiveEnabled
    property alias cfg_MusicReactiveIntensity: slideshowTab.cfg_MusicReactiveIntensity
    property alias cfg_WeatherReactiveEnabled: wallpapersTab.cfg_WeatherReactiveEnabled
    property alias cfg_WeatherLocation: wallpapersTab.cfg_WeatherLocation
    property alias cfg_AchievementsEnabled: desktopTab.cfg_AchievementsEnabled
    property alias cfg_SystemThemeSyncEnabled: desktopTab.cfg_SystemThemeSyncEnabled
    property string settingsFilter: ""
    // Categories/purity/resolution filters only apply to Search browse mode.
    readonly property bool searchFilters: !root.uiSimple && wallpapersTab.browseModeCombo.currentValue === "search"
    // Shows options whose parent option is off (greyed out), so they can be found.
    readonly property bool searching: !root.uiSimple && settingsFilter !== ""
    property bool showAdvancedOptions: false
    property alias currentTab: tabBar.currentIndex
    property alias searchText: settingsSearchField.text
    readonly property bool advancedShown: showAdvancedOptions || searching
    readonly property var tabSearches: [
        wallpapersSearch, filtersSearch, slideshowSearch, desktopSearch, storageSearch, maintenanceSearch
    ]
    readonly property int searchMatches: {
        var sum = 0;
        for (var i = 0; i < tabSearches.length; i++)
            sum += tabSearches[i].matches;
        return sum;
    }

    function tabTitle(name, index) {
        return root.searching ? name + " (" + tabSearches[index].matches + ")" : name;
    }

    // While searching, open the first tab with results if this one has none.
    function showMatchingTab() {
        if (!root.searching || tabSearches[tabBar.currentIndex].matches > 0)
            return ;

        for (var i = 0; i < tabSearches.length; i++) {
            if (tabSearches[i].matches > 0) {
                tabBar.currentIndex = i;
                return ;
            }
        }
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
    // Distro packages install the systemd unit; a KDE Store install only has the
    // script inside this wallpaper package, so it has to be registered first.
    readonly property string helperSetupCommand: {
        var script = Wallhaven.urlToLocalPath(Qt.resolvedUrl("../../tools/install-helper.sh").toString());
        return Wallhaven.helperSetupCommand(script);
    }
    // Give every wrapping help text in a form this as Layout.preferredWidth. A
    // FormLayout sizes its fields by the widest item, and a Label reports the
    // width of its text on ONE line, wrapped or not. Twin forms share that
    // width, so one long text in a hidden tab made the fields of all tabs wider
    // than the window, and the page slid sideways whenever one got focus.
    readonly property real helpTextWidth: Kirigami.Units.gridUnit * 20
    readonly property string capsuleInUse: String((liveWallpaper && liveWallpaper.capsuleSearch) || "")
    property string varietyPreviewSearch: ""

    function copyText(text) {
        settingsClipboardHelper.text = text;
        settingsClipboardHelper.selectAll();
        settingsClipboardHelper.copy();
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
                    wallpapersTab.presetCombo.currentIndex = i;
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
        if (!wallpapersTab.presetUrlField.text.trim())
            return ;

        if (liveWallpaper && liveWallpaper.importPresetFromUrl) {
            liveWallpaper.importPresetFromUrl(wallpapersTab.presetUrlField.text.trim());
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
        if (wallpapersTab.presetCombo.currentIndex < 0 || wallpapersTab.presetCombo.currentIndex >= presets.length)
            return ;

        var url = Wallhaven.buildPresetShareUrl(presets[wallpapersTab.presetCombo.currentIndex]);
        root.copyText(url);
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
            wallpapersTab.searchTextField.text = normalized.SearchText;

        root.setComboValue(wallpapersTab.sortingsCombo, normalized.Sortings);
        root.setComboValue(wallpapersTab.orderCombo, normalized.Order);
        root.setComboValue(wallpapersTab.topRangeCombo, normalized.TopRange);
        root.setComboValue(filtersTab.ratioCombo, normalized.Ratio);
        root.setComboValue(filtersTab.colorCombo, normalized.ColorFilter);
        if (normalized.CategoryGeneral !== undefined)
            filtersTab.generalCheck.checked = normalized.CategoryGeneral;

        if (normalized.CategoryAnime !== undefined)
            filtersTab.animeCheck.checked = normalized.CategoryAnime;

        if (normalized.CategoryPeople !== undefined)
            filtersTab.peopleCheck.checked = normalized.CategoryPeople;

        if (normalized.PuritySfw !== undefined)
            filtersTab.sfwCheck.checked = normalized.PuritySfw;

        if (normalized.PuritySketchy !== undefined)
            filtersTab.sketchyCheck.checked = normalized.PuritySketchy;

        if (normalized.PurityNsfw !== undefined)
            filtersTab.nsfwCheck.checked = normalized.PurityNsfw;

        if (normalized.MinWidth !== undefined)
            filtersTab.minWidthField.text = normalized.MinWidth;

        if (normalized.MinHeight !== undefined)
            filtersTab.minHeightField.text = normalized.MinHeight;

        if (normalized.ExactResolutions !== undefined)
            filtersTab.resolutionsField.text = normalized.ExactResolutions;

        if (normalized.UseBlacklist !== undefined)
            filtersTab.blacklistCheck.checked = normalized.UseBlacklist;

        // Every field has to follow: Apply writes the dialog's values back, so a
        // stale one would undo this part of the preset.
        if (normalized.TimeOfDayEnabled !== undefined) {
            if (liveWallpaper && liveWallpaper.endTimeCapsule)
                liveWallpaper.endTimeCapsule();

            cfg_TimeOfDayEnabled = normalized.TimeOfDayEnabled;
            cfg_ScheduleEnabled = normalized.ScheduleEnabled;
            cfg_WeightedSearchesEnabled = normalized.WeightedSearchesEnabled;
        }

        if (normalized.WeekdaySearch !== undefined)
            cfg_WeekdaySearch = normalized.WeekdaySearch;

        if (normalized.WeekendSearch !== undefined)
            cfg_WeekendSearch = normalized.WeekendSearch;

        if (normalized.WeightedSearches !== undefined)
            cfg_WeightedSearches = normalized.WeightedSearches;

        if (normalized.DaySearch !== undefined)
            wallpapersTab.daySearchField.text = normalized.DaySearch;

        if (normalized.NightSearch !== undefined)
            wallpapersTab.nightSearchField.text = normalized.NightSearch;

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
        var name = wallpapersTab.localPlaylistNameField.text.trim();
        var folder = wallpapersTab.localFolderField.text.trim();
        if (!name || !folder) {
            importExportStatus.text = i18n("Name and folder path are required to save a local playlist.");
            return;
        }
        var entries = currentLocalPlaylists().slice();
        var playlist = {
            name: name,
            path: folder,
            maxDepth: wallpapersTab.localFolderDepthSpin.value,
            exclude: wallpapersTab.localFolderExcludeField.text,
            sortings: wallpapersTab.localSortingsCombo.currentValue || "ascending",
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
        wallpapersTab.presetCombo.model = presets || [];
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
            WeightedSearchesEnabled: cfg_WeightedSearchesEnabled,
            WeightedSearches: cfg_WeightedSearches,
            WallpaperOfDayEnabled: cfg_WallpaperOfDayEnabled,
        });
    }

    function exportSettingsToClipboard() {
        if (!wallpaperConfiguration)
            return ;

        var json = Wallhaven.exportSettingsSnapshot(wallpaperConfiguration);
        root.copyText(json);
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

    Binding {
        target: root
        property: "browseModeSelected"
        value: String(wallpapersTab.cfg_BrowseMode || "")
    }

    Binding {
        target: root
        property: "offlineOnlySelected"
        value: storageTab.cfg_OfflineOnlyMode
    }

    Binding {
        target: root
        property: "dayAwareOfflineSelected"
        value: storageTab.cfg_SmartOfflineEnabled && storageTab.cfg_SmartOfflineDayAware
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
        type: Kirigami.MessageType.Information
        text: i18n("The optional Wallhaven helper is not running. Search, slideshow and cached wallpapers work without it. It is needed for: panel widget, KRunner and shortcuts, KWallet, lock screen sync, local folders, upscaling and cache cleanup.")
            + "\n\n" + i18n("To set it up, run this in a terminal (no sudo):") + "\n" + root.helperSetupCommand
        actions: [
            Kirigami.Action {
                text: i18n("Copy command")
                icon.name: "edit-copy"
                onTriggered: root.copyText(root.helperSetupCommand)
            }
        ]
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
                Layout.fillWidth: true
                Layout.preferredWidth: root.helpTextWidth
                wrapMode: Text.WordWrap
                text: i18n("Optional API key for NSFW/favorites. Later: try Offline playlist or local folder playlists (All settings → Wallpapers) and smart offline (All settings → Storage).")
            }

            QtControls2.TextField {
                id: wizardApiKeyField
                Layout.maximumWidth: root.helpTextWidth

                Kirigami.FormData.label: i18n("API key:")
                Layout.fillWidth: true
                placeholderText: i18n("API key (optional)")
                echoMode: TextInput.Password
                text: storageTab.apiKeyField.text
                onTextEdited: storageTab.apiKeyField.text = text
            }

            QtControls2.TextField {
                id: wizardSearchField
                Layout.maximumWidth: root.helpTextWidth

                Kirigami.FormData.label: i18n("Search:")
                Layout.fillWidth: true
                placeholderText: i18n("Search tags, e.g. nature landscape")
                text: wallpapersTab.searchTextField.text
                onTextEdited: wallpapersTab.searchTextField.text = text
            }

            QtControls2.SpinBox {
                id: wizardIntervalSpin

                Kirigami.FormData.label: i18n("Slideshow interval (min):")
                from: 0
                to: slideshowTab.intervalSpin.to
                // Mirror only; write back on user edits. The old 30-min fallback and
                // 240 cap rewrote the real interval just by opening settings.
                value: slideshowTab.intervalSpin.value
                onValueModified: slideshowTab.intervalSpin.value = value
            }

            QtControls2.Button {
                Kirigami.FormData.label: i18n("Presets:")
                text: i18n("Import curated presets")
                onClicked: root.importCuratedPresets()
            }

            QtControls2.Label {
                Kirigami.FormData.label: i18n("Setup status:")
                Layout.fillWidth: true
                Layout.preferredWidth: root.helpTextWidth
                wrapMode: Text.WordWrap
                opacity: 0.85
                text: root.dbusServiceOnline
                    ? i18n("D-Bus service: online")
                    : i18n("D-Bus service: offline (optional; see the setup command above)")
            }

            QtControls2.Label {
                Kirigami.FormData.label: " "
                Layout.fillWidth: true
                Layout.preferredWidth: root.helpTextWidth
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
                Layout.preferredWidth: root.helpTextWidth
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
            cfg.FileTypeFilter = filtersTab.fileTypeCombo.currentValue;
            cfg.ApiKey = root.effectiveApiKey;
            cfg.Sortings = wallpapersTab.sortingsCombo.currentValue;
            cfg.Order = wallpapersTab.orderCombo.currentValue;
            cfg.TopRange = wallpapersTab.topRangeCombo.currentValue;
            var state = {
                "page": 1,
                "seed": "test",
                "searchQuery": wallpapersTab.searchTextField.text,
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
            var user = wallpapersTab.collectionUserField.text.trim();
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
            wallpapersTab.collectionUserField.text = entry.username;
            wallpapersTab.collectionIdField.text = entry.id;
        }

        function applyShareUrl(raw) {
            var parsed = Wallhaven.parseCollectionShareUrl(raw);
            if (!parsed) {
                errorText = i18n("Could not parse collection URL. Use https://wallhaven.cc/collections/user/id");
                return;
            }
            wallpapersTab.collectionUserField.text = parsed.username;
            wallpapersTab.collectionIdField.text = parsed.id;
            errorText = "";
            refresh();
        }

        function syncPickerSelection() {
            for (var i = 0; i < entries.length; i++) {
                if (entries[i].id === wallpapersTab.collectionIdField.text && entries[i].username === wallpapersTab.collectionUserField.text) {
                    wallpapersTab.collectionPickerCombo.currentIndex = i;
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
            placeholderText: i18n("Search all settings…")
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
        visible: root.searching && root.searchMatches === 0
        text: i18n("No settings match “%1”. Some only appear for a certain browse mode.", root.settingsFilter)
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
            model: wallpapersTab.browseModeCombo.model
            currentIndex: wallpapersTab.browseModeCombo.currentIndex
            onActivated: function(index) {
                wallpapersTab.browseModeCombo.currentIndex = index;
            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: root.helpTextWidth
            visible: root.capsuleInUse !== ""
            wrapMode: Text.WordWrap
            text: i18n("Time capsule in use today: %1. Changing the search ends it for today.", root.capsuleInUse)
        }

        QtControls2.TextField {
            Layout.maximumWidth: root.helpTextWidth
            Kirigami.FormData.label: i18n("Search:")
            Layout.fillWidth: true
            visible: wallpapersTab.browseModeCombo.currentValue === "search"
            placeholderText: i18n("Search tags, e.g. nature landscape")
            enabled: wallpapersTab.searchTextField.usedBySearch
            text: wallpapersTab.searchTextField.text
            onTextEdited: wallpapersTab.searchTextField.text = text
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: root.helpTextWidth
            visible: wallpapersTab.browseModeCombo.currentValue === "search" && !wallpapersTab.searchTextField.usedBySearch
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Another search type is in use: %1. Change it under All settings → Wallpapers.", wallpapersTab.searchTypeName)
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: root.helpTextWidth
            visible: wallpapersTab.browseModeCombo.currentValue !== "search"
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Set up this source under All settings → Wallpapers.")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Categories:")
            visible: wallpapersTab.browseModeCombo.currentValue === "search"

            QtControls2.CheckBox {
                text: i18n("General")
                checked: filtersTab.generalCheck.checked
                onToggled: filtersTab.generalCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("Anime")
                checked: filtersTab.animeCheck.checked
                onToggled: filtersTab.animeCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("People")
                checked: filtersTab.peopleCheck.checked
                onToggled: filtersTab.peopleCheck.checked = checked
            }

        }

        RowLayout {
            Kirigami.FormData.label: i18n("Purity:")
            visible: wallpapersTab.browseModeCombo.currentValue === "search"

            QtControls2.CheckBox {
                text: i18n("SFW")
                checked: filtersTab.sfwCheck.checked
                onToggled: filtersTab.sfwCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("Sketchy")
                checked: filtersTab.sketchyCheck.checked
                onToggled: filtersTab.sketchyCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("NSFW")
                checked: filtersTab.nsfwCheck.checked
                onToggled: filtersTab.nsfwCheck.checked = checked
            }

        }

        RowLayout {
            Kirigami.FormData.label: i18n("Change every:")

            QtControls2.SpinBox {
                from: slideshowTab.intervalSpin.from
                to: slideshowTab.intervalSpin.to
                value: slideshowTab.intervalSpin.value
                onValueModified: slideshowTab.intervalSpin.value = value
            }

            QtControls2.Label {
                text: i18n("minutes (0 = manual only)")
            }

        }

        QtControls2.CheckBox {
            Kirigami.FormData.label: i18n("Slideshow:")
            text: i18n("Paused")
            checked: slideshowTab.slideshowPausedCheck.checked
            onToggled: slideshowTab.slideshowPausedCheck.checked = checked
        }

        QtControls2.ComboBox {
            Kirigami.FormData.label: i18n("Transition:")
            textRole: "label"
            model: slideshowTab.transitionCombo.model
            currentIndex: slideshowTab.transitionCombo.currentIndex
            onActivated: function(index) {
                slideshowTab.transitionCombo.currentIndex = index;
            }
        }

        // Ken Burns and parallax move the image all the time; keep them in sight
        // here so a zooming wallpaper can be traced back to its setting.
        ColumnLayout {
            Kirigami.FormData.label: i18n("Motion:")
            spacing: 0

            QtControls2.CheckBox {
                text: i18n("Slow pan/zoom")
                enabled: !slideshowTab.reducedMotionCheck.checked
                checked: slideshowTab.kenBurnsCheck.checked
                onToggled: slideshowTab.kenBurnsCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("Slowly pan across the wallpaper")
                enabled: !slideshowTab.reducedMotionCheck.checked
                checked: slideshowTab.parallaxCheck.checked
                onToggled: slideshowTab.parallaxCheck.checked = checked
            }

            QtControls2.Label {
                Layout.fillWidth: true
                Layout.preferredWidth: root.helpTextWidth
                visible: slideshowTab.reducedMotionCheck.checked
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
                checked: slideshowTab.pauseInactiveCheck.checked
                onToggled: slideshowTab.pauseInactiveCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("Session is idle")
                checked: slideshowTab.pauseIdleCheck.checked
                onToggled: slideshowTab.pauseIdleCheck.checked = checked
            }

            QtControls2.CheckBox {
                text: i18n("Battery is low")
                checked: slideshowTab.pauseBatteryCheck.checked
                onToggled: slideshowTab.pauseBatteryCheck.checked = checked
            }

        }

        QtControls2.CheckBox {
            Kirigami.FormData.label: i18n("Lock screen:")
            text: i18n("Use the current wallpaper")
            checked: desktopTab.lockScreenCheck.checked
            onToggled: desktopTab.lockScreenCheck.checked = checked
        }

        QtControls2.TextField {
            Layout.maximumWidth: root.helpTextWidth
            Kirigami.FormData.label: i18n("API key:")
            Layout.fillWidth: true
            echoMode: TextInput.Password
            placeholderText: i18n("Optional — needed for NSFW and favorites")
            text: storageTab.apiKeyField.text
            onTextEdited: storageTab.apiKeyField.text = text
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
                text: root.tabTitle(i18n("Wallpapers"), 0)
            }

            QtControls2.TabButton {
                width: implicitWidth
                text: root.tabTitle(i18n("Filters"), 1)
            }

            QtControls2.TabButton {
                width: implicitWidth
                text: root.tabTitle(i18n("Slideshow"), 2)
            }

            QtControls2.TabButton {
                width: implicitWidth
                text: root.tabTitle(i18n("Desktop"), 3)
            }

            QtControls2.TabButton {
                width: implicitWidth
                text: root.tabTitle(i18n("Storage"), 4)
            }

            QtControls2.TabButton {
                width: implicitWidth
                text: root.tabTitle(i18n("Maintenance"), 5)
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
        SettingsWallpapers {
            id: wallpapersTab

            settings: root
        }

        SettingsFilters {
            id: filtersTab

            settings: root
        }

        SettingsSlideshow {
            id: slideshowTab

            settings: root
        }

        SettingsDesktop {
            id: desktopTab

            settings: root
        }

        SettingsStorage {
            id: storageTab

            settings: root
        }

        SettingsMaintenance {
            id: maintenanceTab

            settings: root
        }

    }

    SettingsSearch {
        id: wallpapersSearch

        form: wallpapersTab.sourceForm
        query: root.searching ? root.settingsFilter : ""
        onMatchesChanged: Qt.callLater(root.showMatchingTab)
    }

    SettingsSearch {
        id: filtersSearch

        form: filtersTab.filtersForm
        query: root.searching ? root.settingsFilter : ""
        onMatchesChanged: Qt.callLater(root.showMatchingTab)
    }

    SettingsSearch {
        id: slideshowSearch

        form: slideshowTab.slideshowForm
        query: root.searching ? root.settingsFilter : ""
        onMatchesChanged: Qt.callLater(root.showMatchingTab)
    }

    SettingsSearch {
        id: desktopSearch

        form: desktopTab.desktopForm
        query: root.searching ? root.settingsFilter : ""
        onMatchesChanged: Qt.callLater(root.showMatchingTab)
    }

    SettingsSearch {
        id: storageSearch

        form: storageTab.storageForm
        query: root.searching ? root.settingsFilter : ""
        onMatchesChanged: Qt.callLater(root.showMatchingTab)
    }

    SettingsSearch {
        id: maintenanceSearch

        form: maintenanceTab.maintenanceForm
        query: root.searching ? root.settingsFilter : ""
        onMatchesChanged: Qt.callLater(root.showMatchingTab)
    }

    FolderDialog {
        id: localFolderDialog
        title: i18n("Choose local wallpaper folder")
        onAccepted: {
            var u = String(selectedFolder || "");
            if (u.indexOf("file://") === 0)
                u = decodeURIComponent(u.substring(7));
            if (u)
                wallpapersTab.localFolderField.text = u;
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
