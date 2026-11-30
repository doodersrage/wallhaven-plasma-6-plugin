import "../code/wallhaven.js" as Wallhaven
import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// All settings > Filters: which results qualify.
// config.qml re-exports every cfg_* property below; Plasma only looks there.
QtControls2.ScrollView {
    id: filtersScroll

    required property var settings   // config.qml root
    property alias cfg_FileTypeFilter: fileTypeCombo.currentValue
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
    property alias cfg_ExactResolutions: resolutionsField.text
    property alias cfg_LearnFromLikes: learnFromLikesCheck.checked
    property alias cfg_UseBlacklist: blacklistCheck.checked
    property alias cfg_DedupEnabled: dedupCheck.checked
    property alias cfg_PreferSharpMatches: preferSharpMatchesCheck.checked
    property alias cfg_SmartColorFromWallpaper: smartColorCheck.checked
    property alias animeCheck: animeCheck
    property alias blacklistCheck: blacklistCheck
    property alias colorCombo: colorCombo
    property alias fileTypeCombo: fileTypeCombo
    property alias generalCheck: generalCheck
    property alias minHeightField: minHeightField
    property alias minWidthField: minWidthField
    property alias nsfwCheck: nsfwCheck
    property alias peopleCheck: peopleCheck
    property alias ratioCombo: ratioCombo
    property alias resolutionsField: resolutionsField
    property alias sfwCheck: sfwCheck
    property alias sketchyCheck: sketchyCheck

    contentWidth: availableWidth
    clip: true

    Kirigami.FormLayout {
        id: filtersForm

        width: filtersScroll.availableWidth
        twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

        Kirigami.InlineMessage {
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            visible: !settings.searchFilters && !settings.uiSimple
            type: Kirigami.MessageType.Information
            text: i18n("Category, purity, ratio, color, blacklist, and time-of-day filters apply to Search mode only. Collection and Favorites use the collection API as-is.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Categories")
            Kirigami.FormData.isSection: true
            visible: settings.searchFilters && settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: generalCheck

            Kirigami.FormData.label: i18n("General:")
            text: i18n("Enabled")
            visible: settings.searchFilters
        }

        QtControls2.CheckBox {
            id: animeCheck

            Kirigami.FormData.label: i18n("Anime:")
            text: i18n("Enabled")
            visible: settings.searchFilters
        }

        QtControls2.CheckBox {
            id: peopleCheck

            Kirigami.FormData.label: i18n("People:")
            text: i18n("Enabled")
            visible: settings.searchFilters
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Purity")
            Kirigami.FormData.isSection: true
            visible: settings.searchFilters && settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: sfwCheck

            Kirigami.FormData.label: i18n("SFW:")
            text: i18n("Enabled")
            visible: settings.searchFilters
        }

        QtControls2.CheckBox {
            id: sketchyCheck

            Kirigami.FormData.label: i18n("Sketchy:")
            text: i18n("Enabled")
            visible: settings.searchFilters
        }

        QtControls2.CheckBox {
            id: nsfwCheck

            Kirigami.FormData.label: i18n("NSFW:")
            text: i18n("Enabled")
            visible: settings.searchFilters
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Resolution & Ratio")
            Kirigami.FormData.isSection: true
            visible: settings.searchFilters && settings.settingsFilter === ""
        }

        QtControls2.TextField {
            id: minWidthField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Min width:")
            placeholderText: i18n("Empty = screen width")
            visible: settings.searchFilters
        }

        QtControls2.TextField {
            id: minHeightField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Min height:")
            placeholderText: i18n("Empty = screen height")
            visible: settings.searchFilters
        }

        QtControls2.TextField {
            id: resolutionsField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Exact resolutions:")
            placeholderText: i18n("e.g. 1920x1080,2560x1440")
            visible: settings.searchFilters
        }

        QtControls2.ComboBox {
            id: ratioCombo

            Kirigami.FormData.label: i18n("Ratio:")
            textRole: "label"
            valueRole: "value"
            visible: settings.searchFilters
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
            visible: settings.searchFilters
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
            visible: settings.searchFilters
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
            visible: settings.advancedVisible(["smart", "color", "search"])
            text: i18n("Set color filter from current wallpaper palette")
        }

        QtControls2.CheckBox {
            id: preferSharpMatchesCheck

            Kirigami.FormData.label: i18n("Sharpness:")
            visible: settings.rowVisible(["image", "quality"])
            text: i18n("Favor images that fit this screen")
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: preferSharpMatchesCheck.visible
            text: i18n("Prefer sharper matches (bias random picks toward images that fit your screen size and aspect ratio without heavy upscaling or cropping)")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Tags & blocking")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.TextField {
            id: tagFavoritesField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Favorite tags:")
            placeholderText: i18n("Comma-separated tags boosted in search")
            visible: settings.searchFilters
            text: settings.favoriteTagsText()
            Binding on text {
                when: !tagFavoritesField.activeFocus
                value: settings.favoriteTagsText()
            }
            onEditingFinished: settings.persistFavoriteTags(text)
        }

        QtControls2.CheckBox {
            id: learnFromLikesCheck

            Kirigami.FormData.label: i18n("Learn from likes:")
            visible: settings.advancedVisible(["learn", "likes", "taste"])
            text: i18n("Show wallpapers similar to ones you like more often")
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: learnFromLikesCheck.checked && learnFromLikesCheck.visible
            text: i18n("Likes and dislikes change the odds instead of editing your tag lists. New results are compared by category and colors, cached ones also by tags. Works with random order. Stays on this computer.")
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            visible: learnFromLikesCheck.checked && learnFromLikesCheck.visible
            enabled: settings.liveWallpaper !== null
            text: i18n("Clear learned preferences")
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.resetTasteProfile)
                    settings.liveWallpaper.resetTasteProfile();
            }
        }

        QtControls2.TextField {
            id: tagBlocklistField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Tag blocklist:")
            placeholderText: i18n("Comma-separated tags to exclude, e.g. nsfw, text")
            visible: settings.searchFilters
            text: settings.tagBlocklistText()
            Binding on text {
                when: !tagBlocklistField.activeFocus
                value: settings.tagBlocklistText()
            }
            onEditingFinished: settings.persistTagBlocklist(text)
        }

        QtControls2.CheckBox {
            id: blacklistCheck

            Kirigami.FormData.label: i18n("Account blacklist:")
            text: i18n("Apply Wallhaven tag blacklist (Search + API key)")
            visible: settings.searchFilters
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("Blocked IDs:")
            visible: settings.advancedVisible(["blocked", "ids"])
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.wallpaperConfiguration ? i18n("%1 blocked wallpaper(s)", Wallhaven.parseBlockedIds(settings.wallpaperConfiguration.BlockedIdsJson || "[]").length) : i18n("Apply Wallhaven as the wallpaper type to manage the blocklist.")
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Clear blocklist:")
            visible: settings.advancedVisible(["clear", "blocklist"])
            text: i18n("Clear blocklist")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.clearBlockedIds)
                    settings.liveWallpaper.clearBlockedIds();

            }
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Block the current wallpaper from desktop Wallpaper Actions. Blocked IDs are skipped during search.")
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Repeats")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.CheckBox {
            id: dedupCheck

            Kirigami.FormData.label: i18n("Duplicates:")
            visible: settings.rowVisible(["duplicates"])
            text: i18n("Avoid recent duplicates (saved across restarts, up to 2000 IDs)")
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("Seen history:")
            visible: settings.rowVisible(["seen", "history"])
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            text: settings.liveWallpaper
                ? i18n("%1 wallpaper IDs remembered", settings.liveWallpaper.seenIdsCount || 0)
                : i18n("Open wallpaper settings while Wallhaven is active to see the count")
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            text: i18n("Clear seen history")
            enabled: settings.liveWallpaper !== null && (settings.liveWallpaper.seenIdsCount || 0) > 0
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.clearSeenHistory)
                    settings.liveWallpaper.clearSeenHistory();
            }
        }
    }

}
