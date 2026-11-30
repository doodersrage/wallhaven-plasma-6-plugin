import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// All settings > Maintenance: import/export, history, diagnostics.
// config.qml re-exports every cfg_* property below; Plasma only looks there.
QtControls2.ScrollView {
    id: maintenanceScroll

    required property var settings   // config.qml root
    property alias maintenanceForm: maintenanceForm
    property alias cfg_ScrubSecretsOnExport: scrubSecretsCheck.checked
    property alias cfg_PanelTintEnabled: panelTintCheck.checked
    property alias cfg_PanelBlurStrength: panelBlurStrengthSpin.value
    property alias cfg_VarietyMetadataEnabled: varietyCheck.checked
    property alias cfg_VarietyFolderPath: varietyFolderField.text
    property alias cfg_VarietySymlinkEnabled: varietySymlinkCheck.checked
    property alias cfg_VarietyWatchEnabled: varietyWatchCheck.checked
    property alias cfg_RequestTimeoutSec: requestTimeoutSpin.value
    property alias cfg_RetryDelaySec: retryDelaySpin.value
    property alias cfg_RetryAttempts: retryAttemptsSpin.value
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
        }

        QtControls2.Button {
            readonly property string searchTerms: "laptop mode"
            Kirigami.FormData.label: i18n("Laptop mode:")
            text: i18n("Apply laptop power-saving preset")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.applyLaptopMode)
                    settings.liveWallpaper.applyLaptopMode();
            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "desktop mode profile"
            Kirigami.FormData.label: i18n("Desktop mode:")
            text: i18n("Apply desktop quality preset")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.applyDesktopMode)
                    settings.liveWallpaper.applyDesktopMode();
            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "offline mode profile"
            Kirigami.FormData.label: i18n("Offline mode:")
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
        }

        QtControls2.Button {
            readonly property string searchTerms: "undo settings"
            Kirigami.FormData.label: i18n("Undo settings:")
            text: i18n("Undo last settings change")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.undoLastSettingsChange)
                    settings.liveWallpaper.undoLastSettingsChange();
            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "refresh history"
            Kirigami.FormData.label: i18n("Refresh history:")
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
            readonly property string searchTerms: "clear history"
            Kirigami.FormData.label: i18n("Clear history:")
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
        }

        QtControls2.Button {
            readonly property string searchTerms: "export"
            Kirigami.FormData.label: i18n("Export:")
            text: i18n("Copy settings to clipboard")
            onClicked: settings.exportSettingsToClipboard()
        }

        QtControls2.Button {
            readonly property string searchTerms: "export file"
            Kirigami.FormData.label: i18n("Export file:")
            text: i18n("Save settings to file…")
            enabled: settings.liveWallpaper !== null
            onClicked: settings.exportSettingsDialog.open()
        }

        QtControls2.Button {
            readonly property string searchTerms: "import"
            Kirigami.FormData.label: i18n("Import:")
            text: i18n("Import settings from file…")
            onClicked: settings.importSettingsDialog.open()
        }

        QtControls2.CheckBox {
            id: scrubSecretsCheck
            readonly property string searchTerms: "scrub secret export privacy api"

            Kirigami.FormData.label: i18n("Export privacy:")
            text: i18n("Omit API key from settings / bug-report exports (recommended)")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Diagnostics")
            Kirigami.FormData.isSection: true
        }

        QtControls2.Label {
            readonly property string searchTerms: "api health rate limit status"
            Kirigami.FormData.label: i18n("API health:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            text: settings.liveWallpaper && settings.liveWallpaper.apiHealthSummary
                ? settings.liveWallpaper.apiHealthSummary
                : i18n("Open settings while Wallhaven is the active wallpaper to see live API health.")
        }

        QtControls2.Button {
            readonly property string searchTerms: "api health offline outage"
            readonly property bool applies: !!(settings.liveWallpaper && settings.liveWallpaper._apiOutageOffline)
            Kirigami.FormData.label: " "
            text: i18n("Resume online search")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.clearApiOutageOffline)
                    settings.liveWallpaper.clearApiOutageOffline(true);
            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "api health offline outage"
            readonly property bool applies: !!(settings.liveWallpaper && !settings.liveWallpaper._apiOutageOffline)
            Kirigami.FormData.label: " "
            text: i18n("Use cache until Wallhaven recovers")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.enterApiOutageOffline)
                    settings.liveWallpaper.enterApiOutageOffline(0);
            }
        }

        QtControls2.Label {
            readonly property string searchTerms: "api health rate limit"
            readonly property bool applies: !!(settings.liveWallpaper && settings.liveWallpaper.apiHealth && settings.liveWallpaper.apiHealth.rateLimitCount > 0)
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.liveWallpaper && settings.liveWallpaper.apiHealth
                ? i18n("Rate-limit hits this session: %1. Last at %2.",
                       settings.liveWallpaper.apiHealth.rateLimitCount,
                       settings.liveWallpaper.apiHealth.lastRateLimitAt || "—")
                : ""
        }

        QtControls2.Button {
            readonly property string searchTerms: "setup wizard"
            Kirigami.FormData.label: i18n("Setup wizard:")
            text: i18n("Show setup wizard again")
            onClicked: settings.resetSetupWizard()
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Advanced")
            Kirigami.FormData.isSection: true
        }

        QtControls2.Button {
            readonly property bool applies: !settings.searching

            text: settings.showAdvancedOptions ? i18n("Hide advanced options") : i18n("Show advanced options")
            icon.name: settings.showAdvancedOptions ? "arrow-up" : "arrow-down"
            onClicked: settings.showAdvancedOptions = !settings.showAdvancedOptions
        }

        QtControls2.Label {
            readonly property bool applies: !settings.searching

            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Variety, colors for other programs, network timeouts and bug report tools.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Variety")
            Kirigami.FormData.isSection: true
        }

        QtControls2.CheckBox {
            id: varietyCheck
            readonly property string searchTerms: "variety metadata"
            readonly property bool applies: settings.advancedShown

            Kirigami.FormData.label: i18n("Variety metadata:")
            text: i18n("Write current wallpaper JSON for external tools")
        }

        QtControls2.TextField {
            id: varietyFolderField
            readonly property string searchTerms: "variety folder"
            readonly property bool applies: settings.advancedShown
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Variety folder:")
            placeholderText: i18n("Optional path for Variety integration")
        }

        QtControls2.CheckBox {
            id: varietySymlinkCheck
            readonly property string searchTerms: "variety symlink"
            readonly property bool applies: settings.advancedShown

            Kirigami.FormData.label: i18n("Variety symlink:")
            text: i18n("Symlink cached wallpaper as wallhaven-current.jpg")
            enabled: varietyFolderField.text !== ""
        }

        QtControls2.Button {
            readonly property string searchTerms: "variety bridge"
            readonly property bool applies: settings.advancedShown
            Kirigami.FormData.label: i18n("Variety bridge:")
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
            readonly property bool applies: settings.advancedShown
            Kirigami.FormData.label: " "
            text: i18n("Apply Variety search to Wallhaven")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.applyVarietySearch)
                    settings.liveWallpaper.applyVarietySearch();

            }
        }

        QtControls2.Label {
            readonly property bool applies: settings.advancedShown && settings.varietyPreviewSearch !== ""
            Kirigami.FormData.label: i18n("Variety preview:")
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.varietyPreviewSearch.indexOf("(") === 0
                ? settings.varietyPreviewSearch
                : i18n("Would apply search: %1", settings.varietyPreviewSearch)
        }

        QtControls2.CheckBox {
            id: varietyWatchCheck
            readonly property string searchTerms: "variety watch"
            readonly property bool applies: settings.advancedShown

            Kirigami.FormData.label: i18n("Variety watch:")
            text: i18n("Watch Variety config for changes")
            enabled: settings.liveWallpaper !== null && settings.dbusServiceOnline
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Colors for other programs")
            Kirigami.FormData.isSection: true
        }

        QtControls2.CheckBox {
            id: panelTintCheck
            readonly property string searchTerms: "panel tint hint"
            readonly property bool applies: settings.advancedShown

            Kirigami.FormData.label: i18n("Panel tint hint:")
            text: i18n("Write dominant color JSON for external theming tools")
        }

        QtControls2.SpinBox {
            id: panelBlurStrengthSpin
            readonly property string searchTerms: "panel blur hint"
            readonly property bool applies: settings.advancedShown && (panelTintCheck.checked || settings.searching)

            Kirigami.FormData.label: i18n("Panel blur hint (%):")
            from: 0
            to: 100
            enabled: panelTintCheck.checked
        }

        QtControls2.Label {
            readonly property bool applies: settings.advancedShown && panelTintCheck.checked
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Blur strength is stored in the panel tint JSON for external tools; Plasma panel blur itself is configured in System Settings.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Network")
            Kirigami.FormData.isSection: true
        }

        QtControls2.SpinBox {
            id: requestTimeoutSpin
            readonly property string searchTerms: "request timeout sec"
            readonly property bool applies: settings.advancedShown

            Kirigami.FormData.label: i18n("Request timeout (sec):")
            from: 5
            to: 120
        }

        QtControls2.SpinBox {
            id: retryDelaySpin
            readonly property string searchTerms: "retry delay sec"
            readonly property bool applies: settings.advancedShown

            Kirigami.FormData.label: i18n("Retry delay (sec):")
            from: 1
            to: 300
        }

        QtControls2.SpinBox {
            id: retryAttemptsSpin
            readonly property string searchTerms: "max retry attempts"
            readonly property bool applies: settings.advancedShown

            Kirigami.FormData.label: i18n("Max retry attempts:")
            from: 1
            to: 20
        }

        QtControls2.Label {
            readonly property bool applies: settings.advancedShown
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Timeout is per request. Retries use the delay with exponential backoff, up to the max attempts.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Bug reports")
            Kirigami.FormData.isSection: true
        }

        QtControls2.CheckBox {
            id: debugLogCheck
            readonly property string searchTerms: "debug log diagnostics"
            readonly property bool applies: settings.advancedShown

            Kirigami.FormData.label: i18n("Debug log:")
            text: i18n("Write debug events to cache log file")
        }

        QtControls2.Button {
            readonly property string searchTerms: "debug log"
            readonly property bool applies: settings.advancedShown && (debugLogCheck.checked || settings.searching)
            Kirigami.FormData.label: " "
            text: i18n("Show recent log lines")
            enabled: settings.liveWallpaper !== null && debugLogCheck.checked
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.showDebugLogTail)
                    settings.liveWallpaper.showDebugLogTail();

            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "debug info"
            readonly property bool applies: settings.advancedShown
            Kirigami.FormData.label: i18n("Debug info:")
            text: i18n("Copy debug info")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.copyDebugInfo)
                    settings.liveWallpaper.copyDebugInfo();

            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "github issue"
            readonly property bool applies: settings.advancedShown
            Kirigami.FormData.label: i18n("GitHub issue:")
            text: i18n("Copy GitHub issue template")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.copyGithubIssue)
                    settings.liveWallpaper.copyGithubIssue();

            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "bug report file"
            readonly property bool applies: settings.advancedShown
            Kirigami.FormData.label: i18n("Bug report file:")
            text: i18n("Export bug report JSON…")
            enabled: settings.liveWallpaper !== null
            onClicked: settings.bugReportExportDialog.open()
        }
    }

}
