import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// All settings > Maintenance: import/export, history, diagnostics.
// config.qml re-exports every cfg_* property below; Plasma only looks there.
QtControls2.ScrollView {
    id: maintenanceScroll

    required property var settings   // config.qml root
    property alias cfg_ScrubSecretsOnExport: scrubSecretsCheck.checked
    property alias cfg_DebugLogEnabled: debugLogCheck.checked

    contentWidth: availableWidth
    clip: true

    Kirigami.FormLayout {
        id: maintenanceForm

        width: maintenanceScroll.availableWidth
        twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Quick profiles")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Laptop mode:")
            visible: settings.advancedVisible(["laptop", "mode"])
            text: i18n("Apply laptop power-saving preset")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.applyLaptopMode)
                    settings.liveWallpaper.applyLaptopMode();
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Desktop mode:")
            visible: settings.advancedVisible(["desktop", "mode", "profile"])
            text: i18n("Apply desktop quality preset")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.applyDesktopMode)
                    settings.liveWallpaper.applyDesktopMode();
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Offline mode:")
            visible: settings.advancedVisible(["offline", "mode", "profile"])
            text: i18n("Apply offline / cache-only preset")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.applyOfflineMode)
                    settings.liveWallpaper.applyOfflineMode();
            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Laptop mode enables metered-cache-only, battery pause, idle pause, and turns off Ken Burns / parallax / upscale / original downloads.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("History & undo")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Undo settings:")
            visible: settings.rowVisible(["undo", "settings"])
            text: i18n("Undo last settings change")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.undoLastSettingsChange)
                    settings.liveWallpaper.undoLastSettingsChange();
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Refresh history:")
            visible: settings.advancedVisible(["refresh", "history"])
            text: i18n("Refresh history gallery")
            onClicked: settings.refreshHistoryModel()
        }

        ColumnLayout {
            Kirigami.FormData.label: i18n("Recent:")
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            QtControls2.Label {
                Layout.fillWidth: true
                Layout.preferredWidth: settings.helpTextWidth
                wrapMode: Text.WordWrap
                opacity: 0.7
                visible: settings.historyModel.count === 0
                text: settings.liveWallpaper === null
                    ? i18n("Apply Wallhaven as the wallpaper type to see recent wallpapers.")
                    : i18n("No recent wallpapers yet. They appear here as the slideshow advances.")
            }

            Flow {
                Layout.preferredWidth: settings.helpTextWidth
                Layout.fillWidth: true
                spacing: Kirigami.Units.smallSpacing
                visible: settings.historyModel.count > 0

                Repeater {
                    model: settings.historyModel

                    delegate: Item {
                        width: 88
                        height: 56

                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                if (settings.liveWallpaper && settings.liveWallpaper.showHistoryWallpaper)
                                    settings.liveWallpaper.showHistoryWallpaper(model.id);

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
            visible: settings.advancedVisible(["clear", "history"])
            text: i18n("Clear wallpaper history")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.clearWallpaperHistory) {
                    settings.liveWallpaper.clearWallpaperHistory();
                    settings.refreshHistoryModel();
                }
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Backup")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Export:")
            visible: settings.advancedVisible(["export"])
            text: i18n("Copy settings to clipboard")
            onClicked: settings.exportSettingsToClipboard()
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Export file:")
            visible: settings.advancedVisible(["export", "file"])
            text: i18n("Save settings to file…")
            enabled: settings.liveWallpaper !== null
            onClicked: settings.exportSettingsDialog.open()
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Import:")
            visible: settings.advancedVisible(["import"])
            text: i18n("Import settings from file…")
            onClicked: settings.importSettingsDialog.open()
        }

        QtControls2.CheckBox {
            id: scrubSecretsCheck

            Kirigami.FormData.label: i18n("Export privacy:")
            visible: !settings.uiSimple && settings.rowVisible(["scrub", "secret", "export", "privacy", "api"])
            text: i18n("Omit API key from settings / bug-report exports (recommended)")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Diagnostics")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("API health:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            visible: settings.advancedVisible(["api", "health", "rate", "limit", "status"])
            text: settings.liveWallpaper && settings.liveWallpaper.apiHealthSummary
                ? settings.liveWallpaper.apiHealthSummary
                : i18n("Open settings while Wallhaven is the active wallpaper to see live API health.")
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            visible: settings.advancedVisible(["api", "health", "offline", "outage"])
                && settings.liveWallpaper
                && settings.liveWallpaper._apiOutageOffline
            text: i18n("Resume online search")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.clearApiOutageOffline)
                    settings.liveWallpaper.clearApiOutageOffline(true);
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            visible: settings.advancedVisible(["api", "health", "offline", "outage"])
                && settings.liveWallpaper
                && !settings.liveWallpaper._apiOutageOffline
            text: i18n("Use cache until Wallhaven recovers")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.enterApiOutageOffline)
                    settings.liveWallpaper.enterApiOutageOffline(0);
            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: settings.advancedVisible(["api", "health", "rate", "limit"])
                && settings.liveWallpaper && settings.liveWallpaper.apiHealth
                && settings.liveWallpaper.apiHealth.rateLimitCount > 0
            text: settings.liveWallpaper && settings.liveWallpaper.apiHealth
                ? i18n("Rate-limit hits this session: %1. Last at %2.",
                       settings.liveWallpaper.apiHealth.rateLimitCount,
                       settings.liveWallpaper.apiHealth.lastRateLimitAt || "—")
                : ""
        }

        QtControls2.CheckBox {
            id: debugLogCheck

            Kirigami.FormData.label: i18n("Debug log:")
            text: i18n("Write debug events to cache log file")
            visible: settings.advancedVisible(["debug", "log", "diagnostics"])
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            visible: settings.advancedVisible(["debug", "log"])
            text: i18n("Show recent log lines")
            enabled: settings.liveWallpaper !== null && debugLogCheck.checked
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.showDebugLogTail)
                    settings.liveWallpaper.showDebugLogTail();

            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Debug info:")
            visible: settings.advancedVisible(["debug", "info"])
            text: i18n("Copy debug info")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.copyDebugInfo)
                    settings.liveWallpaper.copyDebugInfo();

            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("GitHub issue:")
            visible: settings.advancedVisible(["github", "issue"])
            text: i18n("Copy GitHub issue template")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.copyGithubIssue)
                    settings.liveWallpaper.copyGithubIssue();

            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Bug report file:")
            visible: settings.advancedVisible(["bug", "report", "file"])
            text: i18n("Export bug report JSON…")
            enabled: settings.liveWallpaper !== null
            onClicked: settings.bugReportExportDialog.open()
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Setup wizard:")
            visible: settings.advancedVisible(["setup", "wizard"])
            text: i18n("Show setup wizard again")
            onClicked: settings.resetSetupWizard()
        }
    }

}
