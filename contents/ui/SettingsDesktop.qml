import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// All settings > Desktop: lock screen, panel, notifications, multi-monitor.
// config.qml re-exports every cfg_* property below; Plasma only looks there.
QtControls2.ScrollView {
    id: desktopScroll

    required property var settings   // config.qml root
    property alias cfg_NotifyOnRefresh: notifyRefreshCheck.checked
    property alias cfg_NotifyOnError: notifyErrorCheck.checked
    property alias cfg_NotifyWithActions: notifyActionsCheck.checked
    property alias cfg_SyncProfilesEnabled: syncProfilesCheck.checked
    property alias cfg_PanelBlurStrength: panelBlurStrengthSpin.value
    property alias cfg_ControlBusEnabled: controlBusCheck.checked
    property alias cfg_SpanScreens: spanScreensCheck.checked
    property alias cfg_SyncAdvanceEnabled: syncAdvanceCheck.checked
    property alias cfg_SyncAdvanceGroup: syncGroupField.text
    property alias cfg_VarietyMetadataEnabled: varietyCheck.checked
    property alias cfg_SyncLockScreen: lockScreenCheck.checked
    property alias cfg_PanelTintEnabled: panelTintCheck.checked
    property alias cfg_VarietyFolderPath: varietyFolderField.text
    property alias cfg_VarietySymlinkEnabled: varietySymlinkCheck.checked
    property alias cfg_VarietyWatchEnabled: varietyWatchCheck.checked
    property alias cfg_AutoPanelAccentEnabled: autoPanelAccentCheck.checked
    property alias cfg_AchievementsEnabled: achievementsCheck.checked
    property alias cfg_SystemThemeSyncEnabled: systemThemeSyncCheck.checked
    property alias lockScreenCheck: lockScreenCheck

    contentWidth: availableWidth
    clip: true

    Kirigami.FormLayout {
        id: desktopForm

        width: desktopScroll.availableWidth
        twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Lock screen")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: lockScreenCheck

            Kirigami.FormData.label: i18n("Lock screen:")
            visible: settings.advancedVisible(["lock", "screen"])
            text: i18n("Copy the current wallpaper to the lock screen")
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: lockScreenCheck.checked
            text: i18n("One screen with this enabled feeds the lock wallpaper for every monitor. Screens without it still repair a blank lock page from the shared copy. Ken Burns, enhance, and parallax stay on the desktop only. Prefer disk cache (and optional original download) for a full-resolution lock image.")
        }

        QtControls2.Label {
            id: lockScreenStatusLabel
            Kirigami.FormData.label: i18n("Lock sync status:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.8
            visible: lockScreenCheck.checked && settings.advancedVisible(["lock", "screen", "status"])
            text: {
                if (!settings.liveWallpaper)
                    return i18n("Apply Wallhaven as the wallpaper type to see sync status.");
                if (!settings.liveWallpaper.lockScreenLastSyncAt)
                    return i18n("Not synced yet this session.");
                var ok = settings.liveWallpaper.lockScreenLastSyncOk;
                var when = settings.liveWallpaper.lockScreenLastSyncAt;
                var path = settings.liveWallpaper.lockScreenLastSyncPath || "";
                return ok
                    ? i18n("Last sync OK at %1 — %2", when, path)
                    : i18n("Last sync failed at %1", when);
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Panel & theme colors")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: panelTintCheck

            Kirigami.FormData.label: i18n("Panel tint hint:")
            visible: settings.advancedVisible(["panel", "tint", "hint"])
            text: i18n("Write dominant color JSON for external theming tools")
        }

        QtControls2.SpinBox {
            id: panelBlurStrengthSpin

            Kirigami.FormData.label: i18n("Panel blur hint (%):")
            visible: settings.advancedVisible(["panel", "blur", "hint"])
            from: 0
            to: 100
            enabled: panelTintCheck.checked
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: panelTintCheck.checked
            text: i18n("Blur strength is stored in the panel tint JSON for external tools; Plasma panel blur itself is configured in System Settings.")
        }

        QtControls2.CheckBox {
            id: autoPanelAccentCheck

            Kirigami.FormData.label: i18n("Auto panel accent:")
            visible: settings.advancedVisible(["auto", "panel", "accent"])
            text: i18n("Apply accent color via plasma-apply-colors when available")
        }

        QtControls2.CheckBox {
            id: systemThemeSyncCheck

            Kirigami.FormData.label: i18n("System theme sync:")
            visible: settings.advancedVisible(["system", "theme", "sync"])
            text: i18n("Also push the wallpaper accent to GTK apps and kdeglobals")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Notifications")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: notifyRefreshCheck

            Kirigami.FormData.label: i18n("On refresh:")
            visible: settings.advancedVisible(["refresh"])
            text: i18n("System notification when wallpaper changes")
        }

        QtControls2.CheckBox {
            id: notifyErrorCheck

            Kirigami.FormData.label: i18n("On errors:")
            visible: settings.advancedVisible(["errors"])
            text: i18n("System notification for errors and warnings")
        }

        QtControls2.CheckBox {
            id: notifyActionsCheck

            Kirigami.FormData.label: i18n("Notification actions:")
            visible: settings.advancedVisible(["notify", "actions", "next", "pause"])
            text: i18n("Add Next / Pause / Open actions on notifications")
        }

        QtControls2.CheckBox {
            id: achievementsCheck

            Kirigami.FormData.label: i18n("Milestone toasts:")
            visible: settings.advancedVisible(["milestone", "toasts"])
            text: i18n("Notify on view-count milestones and daily streaks")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Multiple monitors")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: spanScreensCheck

            Kirigami.FormData.label: i18n("Span screens:")
            visible: settings.advancedVisible(["span", "screens", "monitors"])
            enabled: controlBusCheck.checked
            text: i18n("Stretch one wallpaper across all screens")
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: spanScreensCheck.checked && spanScreensCheck.visible
            text: i18n("Turn this on for every screen. The top-left screen chooses the wallpaper, so set its search (an ultrawide ratio works best). Needs the Wallhaven helper; Ken Burns and parallax are off while spanning.")
        }

        QtControls2.CheckBox {
            id: syncAdvanceCheck

            Kirigami.FormData.label: i18n("Sync advance:")
            visible: settings.advancedVisible(["sync", "advance"])
            text: i18n("Advance all monitors in the same group together")
        }

        QtControls2.TextField {
            id: syncGroupField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Sync group:")
            visible: settings.advancedVisible(["sync", "group"])
            placeholderText: i18n("default")
            enabled: syncAdvanceCheck.checked
        }

        QtControls2.CheckBox {
            id: syncProfilesCheck

            Kirigami.FormData.label: i18n("Sync profiles:")
            visible: settings.advancedVisible(["sync", "profiles"])
            text: i18n("Remember search settings per sync group")
            enabled: syncAdvanceCheck.checked
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Save profile:")
            visible: settings.advancedVisible(["save", "profile"])
            text: i18n("Save search profile for this sync group")
            enabled: settings.liveWallpaper !== null && syncProfilesCheck.checked
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.saveSyncProfileForCurrentGroup)
                    settings.liveWallpaper.saveSyncProfileForCurrentGroup();
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("This screen:")
            visible: settings.advancedVisible(["screen"])
            text: i18n("Use this screen’s name as sync group")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.useScreenNameAsSyncGroup)
                    settings.liveWallpaper.useScreenNameAsSyncGroup();
            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("This screen search:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            visible: settings.advancedVisible(["sync", "search", "monitor"])
            text: {
                var screen = settings.liveWallpaper ? (settings.liveWallpaper.diskCacheNamespace || "") : "";
                var group = syncGroupField.text || "default";
                var search = (settings.searchTextField.text || "").trim() || i18n("(empty)");
                return screen
                    ? i18n("Screen %1 · group %2 · “%3”", screen, group, search)
                    : i18n("Group %1 · “%2”", group, search);
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Copy search:")
            visible: settings.advancedVisible(["copy", "search", "monitors"])
            text: i18n("Copy this search to other screens")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.copySearchToOtherScreens)
                    settings.liveWallpaper.copySearchToOtherScreens();
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Monitor map:")
            visible: settings.advancedVisible(["monitor", "map", "sync"])
            text: i18n("Refresh monitor sync map")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.refreshMonitorTrustMap)
                    settings.liveWallpaper.refreshMonitorTrustMap();
            }
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.85
            visible: settings.advancedVisible(["monitor", "map", "sync"])
                && !!(settings.liveWallpaper && settings.liveWallpaper.monitorTrustMapText)
            text: settings.liveWallpaper ? (settings.liveWallpaper.monitorTrustMapText || "") : ""
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Per-monitor profiles: open wallpaper settings on each screen, set a unique sync group (or use the button above), save a profile, and enable sync profiles. Same group advances together; different groups keep separate searches.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Control & shortcuts")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: controlBusCheck

            Kirigami.FormData.label: i18n("Control bus:")
            visible: settings.advancedVisible(["control", "bus"])
            text: i18n("Accept commands from plasmoid/CLI")
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Use tools/wallhaven-ctl.sh, D-Bus (tools/wallhaven-dbus.py), or the Wallhaven Control plasmoid.")
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("Keyboard shortcuts:")
            visible: settings.advancedVisible(["keyboard", "shortcuts"])
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            text: i18n("Install Meta+Ctrl+Alt+arrow global shortcuts with: ./dev-helper.sh install-shortcuts")
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Swipe the panel widget thumbnail left/right (or use its menu) to like/dislike the current wallpaper's tags.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Variety")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: varietyCheck

            Kirigami.FormData.label: i18n("Variety metadata:")
            visible: settings.advancedVisible(["variety", "metadata"])
            text: i18n("Write current wallpaper JSON for external tools")
        }

        QtControls2.TextField {
            id: varietyFolderField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Variety folder:")
            visible: settings.advancedVisible(["variety", "folder"])
            placeholderText: i18n("Optional path for Variety integration")
        }

        QtControls2.CheckBox {
            id: varietySymlinkCheck

            Kirigami.FormData.label: i18n("Variety symlink:")
            visible: settings.advancedVisible(["variety", "symlink"])
            text: i18n("Symlink cached wallpaper as wallhaven-current.jpg")
            enabled: varietyFolderField.text !== ""
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Variety bridge:")
            visible: settings.advancedVisible(["variety", "bridge"])
            text: i18n("Preview Variety search")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.previewVarietySearch) {
                    settings.liveWallpaper.previewVarietySearch(function(search) {
                        settings.varietyPreviewSearch = search || i18n("(none found)");
                    });
                }
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            text: i18n("Apply Variety search to Wallhaven")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.applyVarietySearch)
                    settings.liveWallpaper.applyVarietySearch();

            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("Variety preview:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: settings.varietyPreviewSearch !== ""
            text: settings.varietyPreviewSearch.indexOf("(") === 0
                ? settings.varietyPreviewSearch
                : i18n("Would apply search: %1", settings.varietyPreviewSearch)
        }

        QtControls2.CheckBox {
            id: varietyWatchCheck

            Kirigami.FormData.label: i18n("Variety watch:")
            visible: settings.advancedVisible(["variety", "watch"])
            text: i18n("Watch Variety config for changes")
            enabled: settings.liveWallpaper !== null && settings.dbusServiceOnline
        }
    }

}
