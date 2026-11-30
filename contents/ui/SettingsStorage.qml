import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// All settings > Storage: API key, disk cache, offline use.
// config.qml re-exports every cfg_* property below; Plasma only looks there.
QtControls2.ScrollView {
    id: storageScroll

    required property var settings   // config.qml root
    readonly property bool smartOfflineRelevant: !settings.uiSimple
        || settings.browseModeSelected === "playlist" || offlineOnlyCheck.checked
    property alias cfg_ApiKey: apiKeyField.text
    property alias cfg_RequestTimeoutSec: requestTimeoutSpin.value
    property alias cfg_RetryDelaySec: retryDelaySpin.value
    property alias cfg_RetryAttempts: retryAttemptsSpin.value
    property alias cfg_DiskCacheEnabled: diskCacheCheck.checked
    property alias cfg_DiskCacheMaxSlots: diskCacheSlotsSpin.value
    property alias cfg_DiskCacheMaxMb: diskCacheMaxMbSpin.value
    property alias cfg_CacheWarmCount: cacheWarmCountSpin.value
    property alias cfg_OfflineCacheFallback: offlineCacheCheck.checked
    property alias cfg_OfflineOnlyMode: offlineOnlyCheck.checked
    property alias cfg_MeteredCacheOnly: meteredCacheCheck.checked
    property alias cfg_UpscaleEnabled: upscaleCheck.checked
    property alias cfg_CacheDownloadOriginal: cacheDownloadOriginalCheck.checked
    property alias cfg_UseKWalletForApiKey: kwalletCheck.checked
    property alias cfg_SmartOfflineEnabled: smartOfflineCheck.checked
    property alias cfg_SmartOfflineDayAware: smartOfflineDayCheck.checked
    property alias cfg_AdaptivePreloadEnabled: adaptivePreloadCheck.checked
    property alias cfg_PreloadCount: preloadCountSpin.value
    property alias apiKeyField: apiKeyField
    property alias offlineOnlyCheck: offlineOnlyCheck

    contentWidth: availableWidth
    clip: true

    Kirigami.FormLayout {
        id: storageForm

        width: storageScroll.availableWidth
        twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Wallhaven account")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.TextField {
            id: apiKeyField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("API key:")
            visible: settings.rowVisible(["api", "key"])
            placeholderText: i18n("Optional; required for NSFW and favorites")
            echoMode: TextInput.Password
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.75
            visible: settings.rowVisible(["api", "key"])
            text: settings.liveWallpaper && settings.liveWallpaper.apiKeyDisplayHint
                ? settings.liveWallpaper.apiKeyDisplayHint
                : i18n("No live wallpaper binding for key status.")
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Validate key:")
            visible: !settings.uiSimple && settings.rowVisible(["validate", "key"])
            text: settings.apiKeyValidator.checking ? i18n("Checking…") : i18n("Test API key")
            enabled: settings.effectiveApiKey !== "" && !settings.apiKeyValidator.checking
            onClicked: settings.apiKeyValidator.validate()
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Clear key:")
            visible: settings.rowVisible(["api", "key", "clear"])
            text: i18n("Clear API key")
            enabled: apiKeyField.text !== "" || (settings.liveWallpaper && settings.liveWallpaper.clearApiKey)
            onClicked: {
                apiKeyField.text = "";
                // The wallpaper stops loading the key from KWallet too;
                // keep this dialog's checkbox from turning that back on.
                kwalletCheck.checked = false;
                if (settings.liveWallpaper && settings.liveWallpaper.clearApiKey)
                    settings.liveWallpaper.clearApiKey(false);
            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: settings.apiKeyValidator.statusText !== ""
            text: settings.apiKeyValidator.statusText
        }

        QtControls2.CheckBox {
            id: kwalletCheck

            Kirigami.FormData.label: i18n("KWallet:")
            text: i18n("Load API key from KWallet on startup (recommended)")
            visible: !settings.uiSimple && settings.rowVisible(["kwallet", "wallet", "api", "key", "secret", "security"])
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Save to KWallet:")
            text: i18n("Save current API key to KWallet")
            visible: !settings.uiSimple && settings.rowVisible(["kwallet", "wallet", "api", "key", "secret", "security"])
            enabled: settings.liveWallpaper !== null && apiKeyField.text.trim() !== ""
            onClicked: {
                if (!settings.liveWallpaper || !settings.liveWallpaper.saveApiKeyToKWallet)
                    return ;

                settings.liveWallpaper.saveApiKeyToKWallet(apiKeyField.text.trim(), function(ok) {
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
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: settings.rowVisible(["kwallet", "wallet", "api", "key", "secret"])
            text: i18n("Moves the key into KWallet (folder org.robertsm.wallhaven, entry apikey) and removes it from the wallpaper settings file.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Disk cache")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: diskCacheCheck

            Kirigami.FormData.label: i18n("Disk cache:")
            visible: settings.advancedVisible(["disk", "cache"])
            text: i18n("Cache recent wallpapers locally; oldest unused are replaced")
        }

        QtControls2.SpinBox {
            id: diskCacheSlotsSpin

            Kirigami.FormData.label: i18n("Max cache slots:")
            visible: settings.advancedVisible(["max", "cache", "slots"])
            from: 5
            to: 200
            enabled: diskCacheCheck.checked
        }

        QtControls2.SpinBox {
            id: diskCacheMaxMbSpin

            Kirigami.FormData.label: i18n("Max cache size (MB):")
            visible: settings.advancedVisible(["max", "cache", "mb", "quota", "size"])
            from: 0
            to: 10240
            enabled: diskCacheCheck.checked
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: diskCacheMaxMbSpin.visible
            text: i18n("0 = no size limit (slot limit still applies). Unpinned oldest entries are pruned first.")
        }

        QtControls2.CheckBox {
            id: cacheDownloadOriginalCheck

            Kirigami.FormData.label: i18n("Cache original file:")
            visible: settings.advancedVisible(["cache", "original", "file"])
            text: i18n("Download the full-resolution file from Wallhaven (requires curl)")
            enabled: diskCacheCheck.checked
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("Per-monitor cache:")
            visible: settings.advancedVisible(["per", "monitor", "cache"])
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.liveWallpaper
                ? i18n("Each screen keeps its own cache files (namespace %1). People/NSFW filters apply per monitor.", settings.liveWallpaper.diskCacheNamespace || "default")
                : i18n("Each monitor keeps separate cache files so filters on one screen do not leak wallpapers to another.")
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("Cache status:")
            visible: settings.advancedVisible(["cache", "status"])
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.liveWallpaper ? i18n("%1 cached wallpaper(s)", settings.liveWallpaper.diskCacheEntryCount) : i18n("Apply Wallhaven as the wallpaper type to see cache stats.")
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Clear cache:")
            visible: settings.advancedVisible(["clear", "cache"])
            text: i18n("Clear disk cache")
            enabled: settings.liveWallpaper !== null && diskCacheCheck.checked
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.clearDiskCache) {
                    settings.liveWallpaper.clearDiskCache();
                    settings.refreshCacheModel();
                }
            }
        }

        QtControls2.SpinBox {
            id: preloadCountSpin

            Kirigami.FormData.label: i18n("Preload count:")
            visible: settings.advancedVisible(["preload", "count"])
            from: 0
            to: 4
            enabled: adaptivePreloadCheck.checked
        }

        QtControls2.CheckBox {
            id: adaptivePreloadCheck

            Kirigami.FormData.label: i18n("Adaptive preload:")
            visible: settings.advancedVisible(["adaptive", "preload"])
            text: i18n("Reduce preloads when offline or metered")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Offline & trips")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: offlineCacheCheck

            Kirigami.FormData.label: i18n("Offline fallback:")
            visible: settings.advancedVisible(["offline", "fallback"])
            text: i18n("Show cached wallpapers when the network fails")
            enabled: diskCacheCheck.checked
        }

        QtControls2.CheckBox {
            id: offlineOnlyCheck

            Kirigami.FormData.label: i18n("Offline only:")
            visible: settings.advancedVisible(["offline", "only"])
            text: i18n("Never use the network; cycle cached wallpapers only")
            enabled: diskCacheCheck.checked
        }

        QtControls2.CheckBox {
            id: meteredCacheCheck

            Kirigami.FormData.label: i18n("Metered network:")
            visible: settings.advancedVisible(["metered", "network"])
            text: i18n("Use cache only on cellular connections")
            enabled: diskCacheCheck.checked
        }

        QtControls2.CheckBox {
            id: smartOfflineCheck
            Kirigami.FormData.label: i18n("Smart offline:")
            text: i18n("Prefer pinned / higher-resolution cache entries when offline or in playlist mode")
            visible: storageScroll.smartOfflineRelevant
                && settings.rowVisible(["smart", "offline", "playlist", "cache"])
        }

        QtControls2.CheckBox {
            id: smartOfflineDayCheck
            Kirigami.FormData.label: i18n("Day-aware offline:")
            text: i18n("Bias cached picks using day/night search words and stored cache tags")
            // Not smartOfflineCheck.visible: reading it while loading is a binding loop.
            visible: storageScroll.smartOfflineRelevant && smartOfflineCheck.checked
                && settings.rowVisible(["smart", "offline", "day", "night", "playlist", "cache"])
            enabled: smartOfflineCheck.checked
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Trip mode:")
            visible: settings.rowVisible(["trip", "offline", "travel"])
            text: i18n("Trip mode 24h (warm + cache only)")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.enterTripModeWithWarm)
                    settings.liveWallpaper.enterTripModeWithWarm(24, cacheWarmCountSpin.value);
            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.75
            visible: settings.rowVisible(["trip", "offline", "travel"])
            text: {
                if (!settings.liveWallpaper)
                    return "";
                var count = settings.liveWallpaper.diskCacheEntryCount || 0;
                var target = cacheWarmCountSpin.value || 0;
                var pct = target > 0 ? Math.min(100, Math.round((count / target) * 100)) : (count > 0 ? 100 : 0);
                return i18n("Current cache fill for trip target: %1%", pct);
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            visible: settings.rowVisible(["trip", "offline", "travel"])
            text: i18n("End trip mode")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.clearTripMode)
                    settings.liveWallpaper.clearTripMode(true);
            }
        }

        QtControls2.SpinBox {
            id: cacheWarmCountSpin

            Kirigami.FormData.label: i18n("Warm cache count:")
            visible: settings.advancedVisible(["warm", "cache", "prefetch"])
            from: 1
            to: 48
            enabled: diskCacheCheck.checked
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Warm cache:")
            visible: settings.advancedVisible(["warm", "cache"])
            text: i18n("Download matching wallpapers into cache now")
            enabled: settings.liveWallpaper !== null && diskCacheCheck.checked
                && !(settings.liveWallpaper && settings.liveWallpaper._warmActive)
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.warmDiskCache)
                    settings.liveWallpaper.warmDiskCache(cacheWarmCountSpin.value);
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            visible: settings.advancedVisible(["warm", "cache", "cancel"])
            text: i18n("Cancel cache warm")
            enabled: settings.liveWallpaper !== null && !!(settings.liveWallpaper && settings.liveWallpaper._warmActive)
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.cancelWarmCache)
                    settings.liveWallpaper.cancelWarmCache();
            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("Warm progress:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            visible: settings.advancedVisible(["warm", "cache", "progress"])
                && !!(settings.liveWallpaper && settings.liveWallpaper._warmActive)
            text: settings.liveWallpaper
                ? i18n("Warming… %1 / %2", settings.liveWallpaper._warmDone || 0, settings.liveWallpaper._warmTarget || 0)
                : ""
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("Trip cache fill:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.8
            visible: settings.advancedVisible(["trip", "cache", "fill"])
            text: {
                if (!settings.liveWallpaper)
                    return i18n("Open wallpaper settings on a desktop to see cache fill.");
                var count = settings.liveWallpaper.diskCacheEntryCount || 0;
                var target = cacheWarmCountSpin.value || 0;
                var pct = target > 0 ? Math.min(100, Math.round((count / target) * 100)) : (count > 0 ? 100 : 0);
                return i18n("Cache fill toward trip target: %1% (%2 / %3)", pct, count, target);
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Prune cache:")
            visible: settings.advancedVisible(["prune", "cache"])
            text: i18n("Prune unpinned entries over slot limit")
            enabled: settings.liveWallpaper !== null && diskCacheCheck.checked
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.pruneUnpinnedCache)
                    settings.liveWallpaper.pruneUnpinnedCache(diskCacheSlotsSpin.value);
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Upscaling")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: upscaleCheck

            Kirigami.FormData.label: i18n("Upscale low-res:")
            visible: settings.advancedVisible(["upscale", "low", "res"])
            text: i18n("Use an external AI upscaler for wallpapers smaller than your screen, if installed")
            enabled: diskCacheCheck.checked
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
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
                if (settings.liveWallpaper === null)
                    return i18n("Apply Wallhaven as the wallpaper type to check.");
                if (!settings.dbusServiceOnline)
                    return i18n("D-Bus service offline; can't check.");
                if (!settings.upscalerStatusKnown)
                    return i18n("Checking…");
                return settings.upscalerAvailable
                    ? i18n("realesrgan-ncnn-vulkan detected.")
                    : i18n("Not found on PATH; using plain scaling. Install: github.com/xinntao/Real-ESRGAN/releases");
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Re-upscale:")
            visible: settings.advancedVisible(["re", "upscale"])
            text: i18n("Re-upscale cached wallpapers")
            enabled: settings.liveWallpaper !== null && upscaleCheck.checked && diskCacheCheck.checked
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.reupscaleCachedWallpapers)
                    settings.liveWallpaper.reupscaleCachedWallpapers();
            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: upscaleCheck.checked
            text: i18n("Applies the upscaler to wallpapers already in the disk cache whose native resolution falls short of your screen. Cache entries saved before this setting existed have no recorded resolution and are skipped; they'll be covered next time they're re-cached.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Cache manager")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Refresh cache list:")
            visible: settings.advancedVisible(["refresh", "cache", "list"])
            text: i18n("Refresh cached wallpapers")
            onClicked: settings.refreshCacheModel()
        }

        QtControls2.TextField {
            id: cacheBrowserFilterField
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Filter cache:")
            placeholderText: i18n("id, tag, category…")
            visible: settings.advancedVisible(["cache", "filter", "tag"])
            text: settings.cacheBrowserFilter
            onTextChanged: {
                settings.cacheBrowserFilter = text;
                settings.refreshCacheModel();
            }
        }

        QtControls2.CheckBox {
            id: cacheBrowserPinnedCheck
            Kirigami.FormData.label: i18n("Pinned only:")
            text: i18n("Show pinned cache entries only")
            visible: settings.advancedVisible(["cache", "pinned", "filter"])
            checked: settings.cacheBrowserPinnedOnly
            onCheckedChanged: {
                settings.cacheBrowserPinnedOnly = checked;
                settings.refreshCacheModel();
            }
        }

        ListView {
            id: cacheList

            Kirigami.FormData.label: i18n("Cached:")
            Layout.preferredWidth: parent.width
            Layout.preferredHeight: Math.min(240, settings.cacheModel.count * 52)
            clip: true
            model: settings.cacheModel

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
                        Layout.maximumWidth: settings.helpTextWidth
                        Layout.fillWidth: true
                        text: model.tags || ""
                        placeholderText: i18n("tags")
                        font.pointSize: 8
                        onEditingFinished: {
                            if (settings.liveWallpaper && settings.liveWallpaper.setCacheEntryTags)
                                settings.liveWallpaper.setCacheEntryTags(model.id, text);
                        }
                    }
                }

                QtControls2.Button {
                    text: model.pinned ? i18n("Unpin") : i18n("Pin")
                    onClicked: {
                        if (!settings.liveWallpaper)
                            return ;

                        if (model.pinned)
                            settings.liveWallpaper.unpinCacheId(model.id);
                        else
                            settings.liveWallpaper.pinCacheId(model.id);
                        settings.refreshCacheModel();
                    }
                }

                QtControls2.Button {
                    text: i18n("Evict")
                    enabled: !model.pinned && settings.liveWallpaper !== null
                    onClicked: {
                        settings.liveWallpaper.evictCacheId(model.id);
                        settings.refreshCacheModel();
                    }
                }

            }

        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Network")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.SpinBox {
            id: requestTimeoutSpin

            Kirigami.FormData.label: i18n("Request timeout (sec):")
            visible: settings.advancedVisible(["request", "timeout", "sec"])
            from: 5
            to: 120
        }

        QtControls2.SpinBox {
            id: retryDelaySpin

            Kirigami.FormData.label: i18n("Retry delay (sec):")
            visible: settings.advancedVisible(["retry", "delay", "sec"])
            from: 1
            to: 300
        }

        QtControls2.SpinBox {
            id: retryAttemptsSpin

            Kirigami.FormData.label: i18n("Max retry attempts:")
            visible: settings.advancedVisible(["max", "retry", "attempts"])
            from: 1
            to: 20
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: !settings.uiSimple
            text: i18n("Timeout is per request. Retries use the delay with exponential backoff, up to the max attempts.")
        }
    }

}
