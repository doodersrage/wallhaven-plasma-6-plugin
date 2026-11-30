import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// All settings > Desktop: lock screen, panel, notifications, multi-monitor.
// config.qml re-exports every cfg_* property below; Plasma only looks there.
QtControls2.ScrollView {
    id: desktopScroll

    required property var settings   // config.qml root
    property alias desktopForm: desktopForm
    property alias cfg_NotifyOnRefresh: notifyRefreshCheck.checked
    property alias cfg_NotifyOnError: notifyErrorCheck.checked
    property alias cfg_NotifyWithActions: notifyActionsCheck.checked
    property alias cfg_SyncProfilesEnabled: syncProfilesCheck.checked
    property alias cfg_ControlBusEnabled: controlBusCheck.checked
    property alias cfg_SpanScreens: spanScreensCheck.checked
    property alias cfg_SyncAdvanceEnabled: syncAdvanceCheck.checked
    property alias cfg_SyncAdvanceGroup: syncGroupField.text
    property alias cfg_SyncLockScreen: lockScreenCheck.checked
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
        }

        QtControls2.CheckBox {
            id: lockScreenCheck
            readonly property string searchTerms: "lock screen"

            Kirigami.FormData.label: i18n("Lock screen:")
            text: i18n("Copy the current wallpaper to the lock screen")
        }

        QtControls2.Label {
            readonly property bool applies: lockScreenCheck.checked
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("One screen with this enabled feeds the lock wallpaper for every monitor. Screens without it still repair a blank lock page from the shared copy. Ken Burns, enhance, and parallax stay on the desktop only. Prefer disk cache (and optional original download) for a full-resolution lock image.")
        }

        QtControls2.Label {
            id: lockScreenStatusLabel
            readonly property string searchTerms: "lock screen status"
            readonly property bool applies: lockScreenCheck.checked
            Kirigami.FormData.label: i18n("Lock sync status:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.8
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
        }

        QtControls2.CheckBox {
            id: autoPanelAccentCheck
            readonly property string searchTerms: "auto panel accent"

            Kirigami.FormData.label: i18n("Auto panel accent:")
            text: i18n("Apply accent color via plasma-apply-colors when available")
        }

        QtControls2.CheckBox {
            id: systemThemeSyncCheck
            readonly property string searchTerms: "system theme sync"

            Kirigami.FormData.label: i18n("System theme sync:")
            text: i18n("Also push the wallpaper accent to GTK apps and kdeglobals")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Notifications")
            Kirigami.FormData.isSection: true
        }

        QtControls2.CheckBox {
            id: notifyRefreshCheck
            readonly property string searchTerms: "refresh"

            Kirigami.FormData.label: i18n("On refresh:")
            text: i18n("System notification when wallpaper changes")
        }

        QtControls2.CheckBox {
            id: notifyErrorCheck
            readonly property string searchTerms: "errors"

            Kirigami.FormData.label: i18n("On errors:")
            text: i18n("System notification for errors and warnings")
        }

        QtControls2.CheckBox {
            id: notifyActionsCheck
            readonly property string searchTerms: "notify actions next pause"

            Kirigami.FormData.label: i18n("Notification actions:")
            text: i18n("Add Next / Pause / Open actions on notifications")
        }

        QtControls2.CheckBox {
            id: achievementsCheck
            readonly property string searchTerms: "milestone toasts"

            Kirigami.FormData.label: i18n("Milestone toasts:")
            text: i18n("Notify on view-count milestones and daily streaks")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Multiple monitors")
            Kirigami.FormData.isSection: true
        }

        QtControls2.CheckBox {
            id: spanScreensCheck
            readonly property string searchTerms: "span screens monitors"

            Kirigami.FormData.label: i18n("Span screens:")
            enabled: controlBusCheck.checked
            text: i18n("Stretch one wallpaper across all screens")
        }

        QtControls2.Label {
            readonly property bool applies: spanScreensCheck.checked
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Turn this on for every screen. The top-left screen chooses the wallpaper, so set its search (an ultrawide ratio works best). Needs the Wallhaven helper; Ken Burns and parallax are off while spanning.")
        }

        QtControls2.CheckBox {
            id: syncAdvanceCheck
            readonly property string searchTerms: "sync advance"

            Kirigami.FormData.label: i18n("Sync advance:")
            text: i18n("Advance all monitors in the same group together")
        }

        QtControls2.TextField {
            id: syncGroupField
            readonly property string searchTerms: "sync group"
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Sync group:")
            placeholderText: i18n("default")
            enabled: syncAdvanceCheck.checked
        }

        QtControls2.CheckBox {
            id: syncProfilesCheck
            readonly property string searchTerms: "sync profiles"

            Kirigami.FormData.label: i18n("Sync profiles:")
            text: i18n("Remember search settings per sync group")
            enabled: syncAdvanceCheck.checked || checked
        }

        QtControls2.Button {
            readonly property string searchTerms: "save profile"
            readonly property bool applies: (syncProfilesCheck.checked || settings.searching)
            Kirigami.FormData.label: i18n("Save profile:")
            text: i18n("Save search profile for this sync group")
            enabled: settings.liveWallpaper !== null && syncProfilesCheck.checked
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.saveSyncProfileForCurrentGroup)
                    settings.liveWallpaper.saveSyncProfileForCurrentGroup();
            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "screen"
            Kirigami.FormData.label: i18n("This screen:")
            text: i18n("Use this screen’s name as sync group")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.useScreenNameAsSyncGroup)
                    settings.liveWallpaper.useScreenNameAsSyncGroup();
            }
        }

        QtControls2.Label {
            readonly property string searchTerms: "sync search monitor"
            Kirigami.FormData.label: i18n("This screen search:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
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
            readonly property string searchTerms: "copy search monitors"
            Kirigami.FormData.label: i18n("Copy search:")
            text: i18n("Copy this search to other screens")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.copySearchToOtherScreens)
                    settings.liveWallpaper.copySearchToOtherScreens();
            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "monitor map sync"
            Kirigami.FormData.label: i18n("Monitor map:")
            text: i18n("Refresh monitor sync map")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.refreshMonitorTrustMap)
                    settings.liveWallpaper.refreshMonitorTrustMap();
            }
        }

        QtControls2.Label {
            readonly property string searchTerms: "monitor map sync"
            readonly property bool applies: !!(settings.liveWallpaper && settings.liveWallpaper.monitorTrustMapText)
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.85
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
        }

        QtControls2.CheckBox {
            id: controlBusCheck
            readonly property string searchTerms: "control bus"

            Kirigami.FormData.label: i18n("Control bus:")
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
            readonly property string searchTerms: "keyboard shortcuts"
            Kirigami.FormData.label: i18n("Keyboard shortcuts:")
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
    }

}
