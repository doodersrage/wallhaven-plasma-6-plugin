import "../code/wallhaven.js" as Wallhaven
import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// All settings > Wallpapers: what to show (source, search, presets, schedules).
// config.qml re-exports every cfg_* property below; Plasma only looks there.
QtControls2.ScrollView {
    id: sourceScroll

    required property var settings   // config.qml root
    property alias cfg_SearchText: searchTextField.text
    property alias cfg_BrowseMode: browseModeCombo.currentValue
    property alias cfg_CollectionUser: collectionUserField.text
    property alias cfg_CollectionId: collectionIdField.text
    property alias cfg_Sortings: sortingsCombo.currentValue
    property alias cfg_LocalSortings: localSortingsCombo.currentValue
    property alias cfg_Order: orderCombo.currentValue
    property alias cfg_TopRange: topRangeCombo.currentValue
    property alias cfg_OfflinePlaylistPinnedOnly: playlistPinnedCheck.checked
    property alias cfg_LocalFolderPath: localFolderField.text
    property alias cfg_LocalFolderMaxDepth: localFolderDepthSpin.value
    property alias cfg_LocalFolderExclude: localFolderExcludeField.text
    property alias cfg_OfflineTagQuery: offlineTagQueryField.text
    property alias cfg_TimeOfDayEnabled: timeOfDayCheck.checked
    property alias cfg_DaySearch: daySearchField.text
    property alias cfg_NightSearch: nightSearchField.text
    property alias cfg_ScheduleEnabled: scheduleCheck.checked
    property alias cfg_WeekdaySearch: weekdaySearchField.text
    property alias cfg_WeekendSearch: weekendSearchField.text
    property alias cfg_CollectionRotationEnabled: collectionRotationCheck.checked
    property alias cfg_WallpaperOfDayEnabled: wallpaperOfDayCheck.checked
    property alias cfg_FavoritesRefreshMin: favoritesRefreshSpin.value
    property alias cfg_WeightedSearchesEnabled: weightedSearchesCheck.checked
    property alias cfg_WeightedSearches: weightedSearchesField.text
    property alias cfg_WeatherReactiveEnabled: weatherReactiveCheck.checked
    property alias cfg_WeatherLocation: weatherLocationField.text
    property alias browseModeCombo: browseModeCombo
    property alias collectionIdField: collectionIdField
    property alias collectionPickerCombo: collectionPickerCombo
    property alias collectionUserField: collectionUserField
    property alias daySearchField: daySearchField
    property alias localFolderDepthSpin: localFolderDepthSpin
    property alias localFolderExcludeField: localFolderExcludeField
    property alias localFolderField: localFolderField
    property alias localPlaylistNameField: localPlaylistNameField
    property alias localSortingsCombo: localSortingsCombo
    property alias nightSearchField: nightSearchField
    property alias orderCombo: orderCombo
    property alias presetCombo: presetCombo
    property alias presetUrlField: presetUrlField
    property alias searchTextField: searchTextField
    property alias sortingsCombo: sortingsCombo
    property alias sourceForm: sourceForm
    property alias searchTypeCombo: searchTypeCombo
    readonly property string searchTypeName: searchTypeCombo.currentText
    property alias topRangeCombo: topRangeCombo

    contentWidth: availableWidth
    clip: true

    Kirigami.FormLayout {
        id: sourceForm

        width: sourceScroll.availableWidth
        twinFormLayouts: typeof appearanceRoot !== "undefined" ? [appearanceRoot.parentLayout] : []

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Source")
            Kirigami.FormData.isSection: true
        }

        QtControls2.ComboBox {
            id: browseModeCombo
            readonly property string searchTerms: "browse mode source search collection playlist offline favorites similar local folder"

            Kirigami.FormData.label: i18n("Browse mode:")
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
            readonly property string searchTerms: "playlist offline cache pinned"
            readonly property bool applies: browseModeCombo.currentValue === "playlist"
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Cycles the disk cache (and optional pinned-only subset) with no network fetches. Pin wallpapers under Storage → Cache manager.")
        }

        QtControls2.Label {
            readonly property bool applies: settings.capsuleInUse !== ""

            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            text: i18n("Time capsule in use today: %1. Changing the search ends it for today.", settings.capsuleInUse)
        }

        QtControls2.CheckBox {
            id: playlistPinnedCheck
            readonly property string searchTerms: "playlist pinned cache offline"
            readonly property bool applies: browseModeCombo.currentValue === "playlist"
            Kirigami.FormData.label: i18n("Playlist pins:")
            text: i18n("Only play pinned cache entries")
        }

        QtControls2.TextField {
            id: offlineTagQueryField
            readonly property string searchTerms: "offline tag filter playlist cache"
            readonly property bool applies: (settings.offlineOnlySelected || browseModeCombo.currentValue === "playlist")
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Offline tag filter:")
            placeholderText: i18n("mountains nature")
            // settings first: the other way round is a binding loop while loading.
        }

        QtControls2.Label {
            readonly property bool applies: offlineTagQueryField.applies
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Only cycle cached wallpapers whose stored tags contain all these words.")
        }

        QtControls2.Label {
            readonly property bool applies: browseModeCombo.currentValue === "similar"
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Keeps searching for wallpapers similar to the one on screen (like:ID). Start in Search or Collection mode first if the screen is empty.")
        }

        // The three switches behind the menu. They keep their own settings, which
        // older versions, backups and presets use.
        QtObject {
            id: timeOfDayCheck
            property bool checked: false
        }

        QtObject {
            id: scheduleCheck
            property bool checked: false
        }

        QtObject {
            id: weightedSearchesCheck
            property bool checked: false
        }

        QtControls2.ComboBox {
            id: searchTypeCombo

            readonly property bool applies: browseModeCombo.currentValue === "search"
            readonly property string type: Wallhaven.searchTypeFor(
                timeOfDayCheck.checked, scheduleCheck.checked, weightedSearchesCheck.checked)

            Kirigami.FormData.label: i18n("Search type:")
            textRole: "label"
            model: [{
                "label": i18n("One search"),
                "value": "single"
            }, {
                "label": i18n("Day and night"),
                "value": "daynight"
            }, {
                "label": i18n("Weekdays and weekends"),
                "value": "week"
            }, {
                "label": i18n("Weighted mix"),
                "value": "weighted"
            }]
            // Only the user changes the switches: settings saved before this menu
            // can have several on, and opening the dialog must not touch them.
            onActivated: function(index) {
                var picked = model[index].value;
                if (picked === type)
                    return;
                var flags = Wallhaven.searchTypeFlags(picked);
                timeOfDayCheck.checked = flags.timeOfDay;
                scheduleCheck.checked = flags.schedule;
                weightedSearchesCheck.checked = flags.weighted;
            }

            Binding on currentIndex {
                value: ["single", "daynight", "week", "weighted"].indexOf(searchTypeCombo.type)
            }
        }

        QtControls2.Label {
            readonly property bool applies: searchTypeCombo.applies && searchTypeCombo.type !== "single"

            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Starting a search yourself, for example from the panel, switches back to one search. These searches are kept for when you choose this type again.")
        }

        QtControls2.TextField {
            id: searchTextField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Search string:")
            placeholderText: i18n("Tags, keywords, e.g. nature anime")
            readonly property string searchTerms: "search tags query"
            // Also what a weighted mix falls back to while its list is empty.
            readonly property bool usedBySearch: searchTypeCombo.type === "single"
                || (searchTypeCombo.type === "weighted"
                    && Wallhaven.parseWeightedSearches(weightedSearchesField.text).length === 0)
            readonly property bool applies: searchTypeCombo.applies && (usedBySearch || settings.searching)
            enabled: usedBySearch
        }

        QtControls2.TextField {
            id: daySearchField
            Layout.maximumWidth: settings.helpTextWidth

            // Day-aware offline picks use these words too, whatever the search type.
            readonly property bool used: settings.dayAwareOfflineSelected
                || (searchTypeCombo.applies && searchTypeCombo.type === "daynight")
            readonly property bool applies: used || (searchTypeCombo.applies && settings.searching)

            Kirigami.FormData.label: i18n("Day search:")
            placeholderText: i18n("6am–8pm")
            enabled: used
        }

        QtControls2.TextField {
            id: nightSearchField
            Layout.maximumWidth: settings.helpTextWidth

            // Day-aware offline picks use these words too, whatever the search type.
            readonly property bool used: settings.dayAwareOfflineSelected
                || (searchTypeCombo.applies && searchTypeCombo.type === "daynight")
            readonly property bool applies: used || (searchTypeCombo.applies && settings.searching)

            Kirigami.FormData.label: i18n("Night search:")
            placeholderText: i18n("8pm–6am")
            enabled: used
        }

        QtControls2.TextField {
            id: weekdaySearchField
            Layout.maximumWidth: settings.helpTextWidth

            readonly property bool applies: searchTypeCombo.applies && (searchTypeCombo.type === "week" || settings.searching)

            Kirigami.FormData.label: i18n("Weekday search:")
            placeholderText: i18n("Mon–Fri")
            enabled: searchTypeCombo.type === "week"
        }

        QtControls2.TextField {
            id: weekendSearchField
            Layout.maximumWidth: settings.helpTextWidth

            readonly property bool applies: searchTypeCombo.applies && (searchTypeCombo.type === "week" || settings.searching)

            Kirigami.FormData.label: i18n("Weekend search:")
            placeholderText: i18n("Sat–Sun")
            enabled: searchTypeCombo.type === "week"
        }

        QtControls2.TextArea {
            id: weightedSearchesField
            Layout.maximumWidth: settings.helpTextWidth
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: TextEdit.Wrap

            readonly property string searchTerms: "weighted searches mix"
            readonly property bool applies: searchTypeCombo.applies && (searchTypeCombo.type === "weighted" || settings.searching)

            Kirigami.FormData.label: i18n("Weighted searches:")
            Layout.fillWidth: true
            enabled: searchTypeCombo.type === "weighted"
            placeholderText: "70|landscape\n30|space"
        }

        QtControls2.Label {
            readonly property bool applies: searchTypeCombo.applies && searchTypeCombo.type === "weighted"

            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("One per line: weight|search. 70 and 30 show about 70% and 30%.")
        }

        QtControls2.Button {
            readonly property bool applies: browseModeCombo.currentValue === "search"
            Kirigami.FormData.label: i18n("Test search:")
            text: settings.searchValidator.checking ? i18n("Testing…") : i18n("Test search")
            enabled: !settings.searchValidator.checking
            onClicked: settings.searchValidator.testSearch()
        }

        QtControls2.Label {
            readonly property bool applies: browseModeCombo.currentValue === "search" && settings.searchValidator.statusText !== ""
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.searchValidator.statusText
        }

        QtControls2.CheckBox {
            id: wallpaperOfDayCheck
            readonly property string searchTerms: "toplist daily wotd"
            readonly property bool applies: browseModeCombo.currentValue === "search"

            Kirigami.FormData.label: i18n("Wallpaper of the day:")
            text: i18n("Use today's Wallhaven toplist (overrides sorting)")
        }

        QtControls2.SpinBox {
            id: favoritesRefreshSpin
            readonly property string searchTerms: "favorites refresh"
            readonly property bool applies: browseModeCombo.currentValue === "favorites"

            Kirigami.FormData.label: i18n("Favorites refresh (min):")
            from: 0
            to: 1440
        }

        QtControls2.TextField {
            id: collectionUserField
            readonly property string searchTerms: "collection user favorites"
            readonly property bool applies: browseModeCombo.currentValue === "collection" || browseModeCombo.currentValue === "favorites"
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Collection user:")
            placeholderText: i18n("Username for collection/favorites override")
        }

        QtControls2.TextField {
            id: collectionIdField
            readonly property string searchTerms: "collection id"
            readonly property bool applies: browseModeCombo.currentValue === "collection"
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Collection ID:")
        }

        QtControls2.TextField {
            id: collectionUrlField
            readonly property string searchTerms: "collection url share"
            readonly property bool applies: browseModeCombo.currentValue === "collection"
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Collection URL:")
            placeholderText: i18n("https://wallhaven.cc/collections/user/12345")
            text: settings.collectionUrlFieldText
            onTextChanged: settings.collectionUrlFieldText = text
        }

        QtControls2.Button {
            readonly property string searchTerms: "collection url share"
            readonly property bool applies: browseModeCombo.currentValue === "collection"
            Kirigami.FormData.label: i18n("Apply URL:")
            text: i18n("Parse collection URL")
            enabled: collectionUrlField.text.trim() !== ""
            onClicked: settings.collectionsLoader.applyShareUrl(collectionUrlField.text.trim())
        }

        QtControls2.Button {
            id: loadCollectionsButton
            readonly property string searchTerms: "collection load browse"
            readonly property bool applies: browseModeCombo.currentValue === "collection"

            Kirigami.FormData.label: i18n("Collections:")
            text: settings.collectionsLoader.loading ? i18n("Loading…") : i18n("Load collections")
            enabled: !settings.collectionsLoader.loading
                && (settings.effectiveApiKey !== "" || collectionUserField.text.trim() !== "")
            onClicked: settings.collectionsLoader.refresh()
        }

        QtControls2.TextField {
            id: collectionFilterField
            readonly property string searchTerms: "collection filter search find"
            readonly property bool applies: browseModeCombo.currentValue === "collection" && settings.collectionsLoader.allEntries.length > 0
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Filter collections:")
            placeholderText: i18n("Filter by name, id, or username")
            onTextChanged: {
                settings.collectionSearchQuery = text.trim();
                settings.collectionsLoader.applyFilter();
            }
        }

        QtControls2.Label {
            readonly property string searchTerms: "collection"
            readonly property bool applies: browseModeCombo.currentValue === "collection"
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("With an API key, loads your collections. Or enter a username / paste a collection URL to browse public collections, then filter by name.")
        }

        QtControls2.ComboBox {
            id: collectionPickerCombo
            readonly property string searchTerms: "collection pick"
            readonly property bool applies: browseModeCombo.currentValue === "collection" && settings.collectionsLoader.entries.length > 0

            Kirigami.FormData.label: i18n("Pick collection:")
            textRole: "display"
            model: settings.collectionsLoader.entries
            onActivated: settings.collectionsLoader.applySelection(currentIndex)
        }

        QtControls2.Label {
            readonly property string searchTerms: "collection"
            readonly property bool applies: browseModeCombo.currentValue === "collection" && settings.collectionsLoader.errorText !== ""
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.collectionsLoader.errorText
        }

        QtControls2.CheckBox {
            id: collectionRotationCheck
            readonly property string searchTerms: "collection rotate"
            readonly property bool applies: browseModeCombo.currentValue === "collection"

            Kirigami.FormData.label: i18n("Rotate collections:")
            text: i18n("Cycle through multiple collections on each advance")
        }

        QtControls2.TextArea {
            id: collectionRotationField
            readonly property string searchTerms: "collection rotate list"
            readonly property bool applies: browseModeCombo.currentValue === "collection" && (collectionRotationCheck.checked || settings.searching)
            Layout.maximumWidth: settings.helpTextWidth
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: TextEdit.Wrap

            Kirigami.FormData.label: i18n("Collection list:")
            placeholderText: i18n("username/id per line (optional # label)")
            enabled: collectionRotationCheck.checked
            text: settings.collectionRotationText()
            Binding on text {
                when: !collectionRotationField.activeFocus
                value: settings.collectionRotationText()
            }
            onEditingFinished: settings.persistCollectionRotation(text)
        }

        QtControls2.TextField {
            id: localFolderField
            readonly property string searchTerms: "local folder path"
            readonly property bool applies: browseModeCombo.currentValue === "local"
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Local folder:")
            placeholderText: i18n("/home/you/Pictures/Wallpapers")
        }

        QtControls2.Button {
            readonly property string searchTerms: "local folder path browse"
            readonly property bool applies: browseModeCombo.currentValue === "local"
            Kirigami.FormData.label: " "
            text: i18n("Browse…")
            onClicked: settings.localFolderDialog.open()
        }

        QtControls2.Label {
            readonly property string searchTerms: "local folder"
            readonly property bool applies: browseModeCombo.currentValue === "local"
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Cycles JPG/PNG/WebP files under this folder (home directory only). No Wallhaven network requests.")
        }

        QtControls2.SpinBox {
            id: localFolderDepthSpin
            readonly property string searchTerms: "local folder depth"
            readonly property bool applies: browseModeCombo.currentValue === "local"
            Kirigami.FormData.label: i18n("Folder depth:")
            from: 0
            to: 8
        }

        QtControls2.TextField {
            id: localFolderExcludeField
            readonly property string searchTerms: "local folder exclude"
            readonly property bool applies: browseModeCombo.currentValue === "local"
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Exclude paths:")
            placeholderText: i18n("thumbnails, .git, Screenshots")
        }

        QtControls2.TextField {
            id: localPlaylistNameField
            readonly property string searchTerms: "local playlist folder"
            readonly property bool applies: browseModeCombo.currentValue === "local"
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Save playlist as:")
            placeholderText: i18n("Desktop Art")
        }

        QtControls2.Button {
            readonly property string searchTerms: "local playlist folder"
            readonly property bool applies: browseModeCombo.currentValue === "local"
            Kirigami.FormData.label: " "
            text: i18n("Save local playlist")
            enabled: localPlaylistNameField.text.trim() !== "" && localFolderField.text.trim() !== ""
            onClicked: settings.saveCurrentLocalPlaylist()
        }

        QtControls2.ComboBox {
            id: localPlaylistCombo
            readonly property string searchTerms: "local playlist folder"
            readonly property bool applies: browseModeCombo.currentValue === "local"
            Kirigami.FormData.label: i18n("Local playlists:")
            textRole: "name"
            model: settings.currentLocalPlaylists()
        }

        QtControls2.Button {
            readonly property string searchTerms: "local playlist folder"
            readonly property bool applies: browseModeCombo.currentValue === "local"
            Kirigami.FormData.label: " "
            text: i18n("Apply local playlist")
            enabled: localPlaylistCombo.currentIndex >= 0
            onClicked: {
                var entries = settings.currentLocalPlaylists();
                if (localPlaylistCombo.currentIndex < 0 || localPlaylistCombo.currentIndex >= entries.length)
                    return;
                var pl = entries[localPlaylistCombo.currentIndex];
                Wallhaven.applyLocalPlaylist(pl, settings.wallpaperConfiguration);
                localFolderField.text = pl.path || "";
                localFolderDepthSpin.value = pl.maxDepth || 3;
                localFolderExcludeField.text = pl.exclude || "";
                settings.setComboValue(localSortingsCombo, pl.sortings || "ascending");
                settings.setComboValue(browseModeCombo, "local");
                localPlaylistCombo.model = settings.currentLocalPlaylists();
                settings.importExportStatus.text = i18n("Applied local playlist \"%1\".", pl.name);
            }
        }

        QtControls2.Button {
            readonly property string searchTerms: "local playlist folder"
            readonly property bool applies: browseModeCombo.currentValue === "local"
            Kirigami.FormData.label: " "
            text: i18n("Delete local playlist")
            enabled: localPlaylistCombo.currentIndex >= 0
            onClicked: {
                var entries = settings.currentLocalPlaylists().slice();
                if (localPlaylistCombo.currentIndex < 0 || localPlaylistCombo.currentIndex >= entries.length)
                    return;
                var name = entries[localPlaylistCombo.currentIndex].name;
                entries.splice(localPlaylistCombo.currentIndex, 1);
                settings.persistLocalPlaylists(entries);
                localPlaylistCombo.model = entries;
                localPlaylistCombo.currentIndex = -1;
                settings.importExportStatus.text = i18n("Deleted local playlist \"%1\".", name);
            }
        }

        QtControls2.ComboBox {
            id: localSortingsCombo
            readonly property string searchTerms: "local sorting"
            readonly property bool applies: browseModeCombo.currentValue === "local"

            Kirigami.FormData.label: i18n("Local sorting:")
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
        }

        QtControls2.ComboBox {
            id: sortingsCombo
            readonly property bool applies: browseModeCombo.currentValue === "search"

            Kirigami.FormData.label: i18n("API sorting:")
            textRole: "label"
            valueRole: "value"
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
            readonly property bool applies: browseModeCombo.currentValue === "search" && sortingsCombo.currentValue === "toplist"

            Kirigami.FormData.label: i18n("Toplist range:")
            textRole: "label"
            valueRole: "value"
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
            readonly property bool applies: browseModeCombo.currentValue === "search"

            Kirigami.FormData.label: i18n("API order:")
            textRole: "label"
            valueRole: "value"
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
        }

        QtControls2.TextField {
            id: savedSearchNameField
            readonly property string searchTerms: "saved search history"
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Saved search:")
            placeholderText: i18n("Name for current search")
            text: settings.savedSearchNameFieldText
            onTextChanged: settings.savedSearchNameFieldText = text
        }

        QtControls2.Button {
            readonly property string searchTerms: "saved search"
            Kirigami.FormData.label: " "
            text: i18n("Save current search")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.saveCurrentAsSavedSearch)
                    settings.liveWallpaper.saveCurrentAsSavedSearch(savedSearchNameField.text);
            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("A saved search keeps the search text and purity. Use it from the panel widget.")
        }

        QtControls2.TextField {
            id: presetNameField
            readonly property bool applies: settings.searchFilters
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Preset name:")
            placeholderText: i18n("e.g. Anime night")
        }

        QtControls2.ComboBox {
            id: presetCombo
            readonly property bool applies: settings.searchFilters

            Kirigami.FormData.label: i18n("Saved presets:")
            textRole: "name"
            model: settings.currentPresets()
        }

        QtControls2.Button {
            readonly property bool applies: settings.searchFilters
            Kirigami.FormData.label: i18n("Save preset:")
            text: i18n("Save as preset")
            onClicked: {
                var name = presetNameField.text.trim();
                if (!name)
                    return ;

                var presets = settings.currentPresets().slice();
                var preset = Wallhaven.buildPresetFromConfig(name, settings.buildCurrentConfigObject());
                if (settings.liveWallpaper && settings.liveWallpaper.currentWallpaperId
                        && settings.liveWallpaper.currentWallpaperId !== "wallpaper")
                    preset.SampleWallpaperId = settings.liveWallpaper.currentWallpaperId;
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

                settings.persistPresets(presets);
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

        QtControls2.Label {
            readonly property bool applies: settings.searchFilters

            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("A preset also keeps categories, sorting, resolution and other filters. Use it here or share it.")
        }

        QtControls2.Button {
            readonly property bool applies: settings.searchFilters
            Kirigami.FormData.label: i18n("Apply preset:")
            text: i18n("Apply selected preset")
            enabled: presetCombo.currentIndex >= 0
            onClicked: settings.applySearchPreset(settings.currentPresets()[presetCombo.currentIndex])
        }

        QtControls2.Button {
            readonly property bool applies: settings.searchFilters
            Kirigami.FormData.label: i18n("Delete preset:")
            text: i18n("Delete selected preset")
            enabled: presetCombo.currentIndex >= 0
            onClicked: {
                var presets = settings.currentPresets().slice();
                presets.splice(presetCombo.currentIndex, 1);
                settings.persistPresets(presets);
                presetCombo.currentIndex = -1;
            }
        }

        QtControls2.Button {
            readonly property bool applies: settings.searchFilters
            Kirigami.FormData.label: i18n("Share preset:")
            text: i18n("Copy preset share URL")
            enabled: presetCombo.currentIndex >= 0
            onClicked: settings.shareSelectedPresetUrl()
        }

        QtControls2.TextField {
            id: presetUrlField
            readonly property bool applies: settings.searchFilters
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Preset URL:")
            placeholderText: i18n("wallhaven://preset/… or https://…/preset.json")
        }

        QtControls2.Button {
            readonly property bool applies: settings.searchFilters
            Kirigami.FormData.label: i18n("Import URL:")
            text: i18n("Import preset from URL")
            enabled: presetUrlField.text.trim() !== "" && settings.liveWallpaper !== null
            onClicked: settings.importPresetFromUrlField()
        }

        QtControls2.Label {
            readonly property bool applies: settings.searchFilters
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Accepts wallhaven:// share links or raw JSON from https (GitHub raw, gist, pastebin, etc.).")
        }

        QtControls2.Button {
            readonly property bool applies: settings.searchFilters
            Kirigami.FormData.label: i18n("Import curated:")
            text: i18n("Import curated presets")
            onClicked: settings.importCuratedPresets()
        }

        QtControls2.Button {
            readonly property bool applies: settings.searchFilters
            Kirigami.FormData.label: i18n("Import community:")
            text: i18n("Import community presets")
            onClicked: settings.importCommunityPresets()
        }

        QtControls2.Label {
            readonly property bool applies: settings.searchFilters
            Kirigami.FormData.label: i18n("Preset browser:")
            text: i18n("Bundled packs (one-click import):")
        }

        QtControls2.TextField {
            id: presetBrowserFilterField
            readonly property bool applies: settings.searchFilters
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Find preset:")
            placeholderText: i18n("name or search words")
            text: settings.presetBrowserFilter
            onTextChanged: settings.presetBrowserFilter = text
        }

        Flow {
            readonly property bool applies: settings.searchFilters
            Layout.preferredWidth: settings.helpTextWidth
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Repeater {
                model: {
                    var all = Wallhaven.bundledCuratedPresets().concat(Wallhaven.bundledCommunityPresets());
                    var q = String(settings.presetBrowserFilter || "").trim().toLowerCase();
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
                        var merged = Wallhaven.mergePresetLists(settings.currentPresets(), [modelData]);
                        settings.persistPresets(merged);
                        settings.importExportStatus.text = i18n("Imported preset \"%1\".", modelData.name);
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
            readonly property bool applies: settings.searchFilters && settings.importExportStatus.text !== ""
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: settings.importExportStatus.text
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Automatic search changes")
            Kirigami.FormData.isSection: true
        }

        QtControls2.TextArea {
            id: timeCapsuleField
            readonly property string searchTerms: "time capsules"
            Layout.maximumWidth: settings.helpTextWidth
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: TextEdit.Wrap

            Kirigami.FormData.label: i18n("Time capsules:")
            placeholderText: i18n("12-25|christmas snow|Holiday surprise — 2026-09-01|back to school city")
            text: settings.timeCapsuleText()
            Binding on text {
                when: !timeCapsuleField.activeFocus
                value: settings.timeCapsuleText()
            }
            onEditingFinished: settings.persistTimeCapsules(text)
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Uses another search for one day, then goes back to your usual one. Your settings stay the same. Starting a search yourself ends it for that day. One per line: date|search query|optional label. MM-DD repeats every year; YYYY-MM-DD is used once.")
        }

        QtControls2.CheckBox {
            id: weatherReactiveCheck
            readonly property string searchTerms: "weather reactive search"

            Kirigami.FormData.label: i18n("Weather-reactive search:")
            text: i18n("Bias search toward rain/snow/storm tags matching local weather")
        }

        QtControls2.TextField {
            id: weatherLocationField
            readonly property string searchTerms: "weather location"
            readonly property bool applies: (weatherReactiveCheck.checked || settings.searching)
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Weather location:")
            placeholderText: i18n("City name, or \"lat,lon\"")
            enabled: weatherReactiveCheck.checked
        }

        QtControls2.Label {
            readonly property bool applies: weatherReactiveCheck.checked
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Uses the free Open-Meteo API (no key required); location is geocoded once and cached.")
        }
    }

}
