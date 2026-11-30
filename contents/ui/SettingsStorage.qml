import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// All settings > Storage: API key, disk cache, offline use.
// config.qml re-exports every cfg_* property below; Plasma only looks there.
QtControls2.ScrollView {
    id: storageScroll

    required property var settings   // config.qml root
    property alias storageForm: storageForm
        property alias cfg_ApiKey: apiKeyField.text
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
        }

        QtControls2.TextField {
            id: apiKeyField
            readonly property string searchTerms: "api key"
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("API key:")
            placeholderText: i18n("Optional; required for NSFW and favorites")
            echoMode: TextInput.Password
        }

        QtControls2.Label {
            readonly property string searchTerms: "api key"
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.75
            text: settings.liveWallpaper && settings.liveWallpaper.apiKeyDisplayHint
                ? settings.liveWallpaper.apiKeyDisplayHint
                : i18n("No live wallpaper binding for key status.")
        }

        QtControls2.Button {
            readonly property string searchTerms: "validate key"
            Kirigami.FormData.label: i18n("Validate key:")
            text: settings.apiKeyValidator.checking ? i18n("Checking…") : i18n("Test API key")
            enabled: settings.effectiveApiKey !== "" && !settings.apiKeyValidator.checking
            onClicked: settings.apiKeyValidator.validate()
        }

        QtControls2.Button {
            readonly property string searchTerms: "api key clear"
            Kirigami.FormData.label: i18n("Clear key:")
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
            readonly property bool applies: settings.apiKeyValidator.statusText !== ""
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.apiKeyValidator.statusText
        }

        QtControls2.CheckBox {
            id: kwalletCheck
            readonly property string searchTerms: "kwallet wallet api key secret security"

            Kirigami.FormData.label: i18n("KWallet:")
            text: i18n("Load API key from KWallet on startup (recommended)")
        }

        QtControls2.Button {
            readonly property string searchTerms: "kwallet wallet api key secret security"
            Kirigami.FormData.label: i18n("Save to KWallet:")
            text: i18n("Save current API key to KWallet")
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
            readonly property string searchTerms: "kwallet wallet api key secret"
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Moves the key into KWallet (folder org.robertsm.wallhaven, entry apikey) and removes it from the wallpaper settings file.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Disk cache")
            Kirigami.FormData.isSection: true
        }

        QtControls2.CheckBox {
            id: diskCacheCheck
            readonly property string searchTerms: "disk cache"

            Kirigami.FormData.label: i18n("Disk cache:")
            text: i18n("Cache recent wallpapers locally; oldest unused are replaced")
        }

        QtControls2.SpinBox {
            id: diskCacheSlotsSpin
            readonly property string searchTerms: "max cache slots"
            readonly property bool applies: (diskCacheCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Max cache slots:")
            from: 5
            to: 200
            enabled: diskCacheCheck.checked
        }

        QtControls2.SpinBox {
            id: diskCacheMaxMbSpin
            readonly property string searchTerms: "max cache mb quota size"
            readonly property bool applies: (diskCacheCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Max cache size (MB):")
            from: 0
            to: 10240
            enabled: diskCacheCheck.checked
        }

        QtControls2.Label {
            readonly property bool applies: diskCacheMaxMbSpin.applies
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("0 = no size limit (slot limit still applies). Unpinned oldest entries are pruned first.")
        }

        QtControls2.CheckBox {
            id: cacheDownloadOriginalCheck
            readonly property string searchTerms: "cache original file"
            readonly property bool applies: (diskCacheCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Cache original file:")
            text: i18n("Download the full-resolution file from Wallhaven (requires curl)")
            enabled: diskCacheCheck.checked
        }

        QtControls2.Label {
            readonly property string searchTerms: "per monitor cache"
            Kirigami.FormData.label: i18n("Per-monitor cache:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.liveWallpaper
                ? i18n("Each screen keeps its own cache files (namespace %1). People/NSFW filters apply per monitor.", settings.liveWallpaper.diskCacheNamespace || "default")
                : i18n("Each monitor keeps separate cache files so filters on one screen do not leak wallpapers to another.")
        }

        QtControls2.Label {
            readonly property string searchTerms: "cache status"
            Kirigami.FormData.label: i18n("Cache status:")
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.liveWallpaper ? i18n("%1 cached wallpaper(s)", settings.liveWallpaper.diskCacheEntryCount) : i18n("Apply Wallhaven as the wallpaper type to see cache stats.")
        }

        QtControls2.Button {
            readonly property string searchTerms: "clear cache"
            readonly property bool applies: (diskCacheCheck.checked || settings.searching)
            Kirigami.FormData.label: i18n("Clear cache:")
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
            readonly property string searchTerms: "preload count"

            Kirigami.FormData.label: i18n("Preload count:")
            from: 0
            to: 4
        }

        QtControls2.CheckBox {
            id: adaptivePreloadCheck
            readonly property string searchTerms: "adaptive preload"

            Kirigami.FormData.label: i18n("Adaptive preload:")
            text: i18n("Reduce preloads when offline or metered")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Offline & trips")
            Kirigami.FormData.isSection: true
        }

        QtControls2.CheckBox {
            id: offlineCacheCheck
            readonly property string searchTerms: "offline fallback"
            readonly property bool applies: (diskCacheCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Offline fallback:")
            text: i18n("Show cached wallpapers when the network fails")
            enabled: diskCacheCheck.checked
        }

        QtControls2.CheckBox {
            id: offlineOnlyCheck
            readonly property string searchTerms: "offline only"

            Kirigami.FormData.label: i18n("Offline only:")
            text: i18n("Never use the network; cycle cached wallpapers only")
            // Works without the cache too, so it must always be possible to turn off.
            enabled: diskCacheCheck.checked || checked
        }

        QtControls2.CheckBox {
            id: meteredCacheCheck
            readonly property string searchTerms: "metered network"

            Kirigami.FormData.label: i18n("Metered network:")
            text: i18n("Use cache only on cellular connections")
            // Works without the cache too, so it must always be possible to turn off.
            enabled: diskCacheCheck.checked || checked
        }

        QtControls2.CheckBox {
            id: smartOfflineCheck
            readonly property string searchTerms: "smart offline playlist cache"
            Kirigami.FormData.label: i18n("Smart offline:")
            text: i18n("Prefer pinned / higher-resolution cache entries when offline or in playlist mode")
        }

        QtControls2.CheckBox {
            id: smartOfflineDayCheck
            readonly property string searchTerms: "smart offline day night playlist cache"
            readonly property bool applies: smartOfflineCheck.checked || settings.searching
            Kirigami.FormData.label: i18n("Day-aware offline:")
            text: i18n("Bias cached picks using day/night search words and stored cache tags")
            enabled: smartOfflineCheck.checked
        }

        QtControls2.Button {
            readonly property string searchTerms: "trip offline travel"
            Kirigami.FormData.label: i18n("Trip mode:")
            text: i18n("Trip mode 24h (warm + cache only)")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.enterTripModeWithWarm)
                    settings.liveWallpaper.enterTripModeWithWarm(24, cacheWarmCountSpin.value);
            }
        }

        QtControls2.Label {
            readonly property string searchTerms: "trip offline travel"
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.75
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
            readonly property string searchTerms: "trip offline travel"
            Kirigami.FormData.label: " "
            text: i18n("End trip mode")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.clearTripMode)
                    settings.liveWallpaper.clearTripMode(true);
            }
        }

        QtControls2.SpinBox {
            id: cacheWarmCountSpin
            readonly property string searchTerms: "warm cache prefetch"
            readonly property bool applies: (diskCacheCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Warm cache count:")
            from: 1
            to: 48
            enabled: diskCacheCheck.checked
        }

        QtControls2.Button {
            readonly property string searchTerms: "warm cache"
            readonly property bool applies: (diskCacheCheck.checked || settings.searching)
            Kirigami.FormData.label: i18n("Warm cache:")
            text: i18n("Download matching wallpapers into cache now")
            enabled: settings.liveWallpaper !== null && diskCacheCheck.checked
                && !(settings.liveWallpaper && settings.liveWallpaper._warmActive)
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.warmDiskCache)
                    settings.liveWallpaper.warmDiskCache(cacheWarmCountSpin.value);
            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "warm cache cancel"
            Kirigami.FormData.label: " "
            text: i18n("Cancel cache warm")
            enabled: settings.liveWallpaper !== null && !!(settings.liveWallpaper && settings.liveWallpaper._warmActive)
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.cancelWarmCache)
                    settings.liveWallpaper.cancelWarmCache();
            }
        }

        QtControls2.Label {
            readonly property string searchTerms: "warm cache progress"
            readonly property bool applies: !!(settings.liveWallpaper && settings.liveWallpaper._warmActive)
            Kirigami.FormData.label: i18n("Warm progress:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            text: settings.liveWallpaper
                ? i18n("Warming… %1 / %2", settings.liveWallpaper._warmDone || 0, settings.liveWallpaper._warmTarget || 0)
                : ""
        }

        QtControls2.Label {
            readonly property string searchTerms: "trip cache fill"
            Kirigami.FormData.label: i18n("Trip cache fill:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.8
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
            readonly property string searchTerms: "prune cache"
            readonly property bool applies: (diskCacheCheck.checked || settings.searching)
            Kirigami.FormData.label: i18n("Prune cache:")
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
        }

        QtControls2.CheckBox {
            id: upscaleCheck
            readonly property string searchTerms: "upscale low res"
            readonly property bool applies: (diskCacheCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Upscale low-res:")
            text: i18n("Use an external AI upscaler for wallpapers smaller than your screen, if installed")
            enabled: diskCacheCheck.checked
        }

        QtControls2.Label {
            readonly property bool applies: upscaleCheck.checked
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Requires the D-Bus service and realesrgan-ncnn-vulkan on your PATH, and disk cache enabled above. Falls back to plain scaling when either is missing.")
        }

        QtControls2.Label {
            readonly property bool applies: upscaleCheck.checked
            Kirigami.FormData.label: i18n("Upscaler status:")
            wrapMode: Text.WordWrap
            opacity: 0.7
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
            readonly property string searchTerms: "re upscale"
            readonly property bool applies: ((upscaleCheck.checked && diskCacheCheck.checked) || settings.searching)
            Kirigami.FormData.label: i18n("Re-upscale:")
            text: i18n("Re-upscale cached wallpapers")
            enabled: settings.liveWallpaper !== null && upscaleCheck.checked && diskCacheCheck.checked
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.reupscaleCachedWallpapers)
                    settings.liveWallpaper.reupscaleCachedWallpapers();
            }
        }

        QtControls2.Label {
            readonly property bool applies: upscaleCheck.checked
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Applies the upscaler to wallpapers already in the disk cache whose native resolution falls short of your screen. Cache entries saved before this setting existed have no recorded resolution and are skipped; they'll be covered next time they're re-cached.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Cache manager")
            Kirigami.FormData.isSection: true
        }

        QtControls2.Button {
            readonly property string searchTerms: "refresh cache list"
            Kirigami.FormData.label: i18n("Refresh cache list:")
            text: i18n("Refresh cached wallpapers")
            onClicked: settings.refreshCacheModel()
        }

        QtControls2.TextField {
            id: cacheBrowserFilterField
            readonly property string searchTerms: "cache filter tag"
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Filter cache:")
            placeholderText: i18n("id, tag, category…")
            text: settings.cacheBrowserFilter
            onTextChanged: {
                settings.cacheBrowserFilter = text;
                settings.refreshCacheModel();
            }
        }

        QtControls2.CheckBox {
            id: cacheBrowserPinnedCheck
            readonly property string searchTerms: "cache pinned filter"
            Kirigami.FormData.label: i18n("Pinned only:")
            text: i18n("Show pinned cache entries only")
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
    }

}
