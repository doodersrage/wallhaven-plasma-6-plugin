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
    property alias timeOfDayCheck: timeOfDayCheck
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
            visible: settings.settingsFilter === ""
        }

        QtControls2.ComboBox {
            id: browseModeCombo

            Kirigami.FormData.label: i18n("Browse mode:")
            visible: settings.rowVisible(["browse", "mode", "source", "search", "collection", "playlist", "offline", "favorites", "similar", "local", "folder"])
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
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: browseModeCombo.currentValue === "playlist" && settings.rowVisible(["playlist", "offline", "cache", "pinned"])
            text: i18n("Cycles the disk cache (and optional pinned-only subset) with no network fetches. Pin wallpapers under Storage → Cache manager.")
        }

        QtControls2.CheckBox {
            id: playlistPinnedCheck
            Kirigami.FormData.label: i18n("Playlist pins:")
            text: i18n("Only play pinned cache entries")
            visible: browseModeCombo.currentValue === "playlist" && settings.rowVisible(["playlist", "pinned", "cache", "offline"])
        }

        QtControls2.TextField {
            id: offlineTagQueryField
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Offline tag filter:")
            placeholderText: i18n("mountains nature")
            // settings first: the other way round is a binding loop while loading.
            visible: (settings.offlineOnlySelected || browseModeCombo.currentValue === "playlist")
                && settings.rowVisible(["offline", "tag", "filter", "playlist", "cache"])
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: offlineTagQueryField.visible
            text: i18n("Only cycle cached wallpapers whose stored tags contain all these words.")
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: browseModeCombo.currentValue === "similar"
            text: i18n("Keeps searching for wallpapers similar to the one on screen (like:ID). Start in Search or Collection mode first if the screen is empty.")
        }

        QtControls2.TextField {
            id: searchTextField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Search string:")
            placeholderText: i18n("Tags, keywords, e.g. nature anime")
            visible: browseModeCombo.currentValue === "search" && settings.fieldVisible(["search", "tags", "query"])
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Test search:")
            text: settings.searchValidator.checking ? i18n("Testing…") : i18n("Test search")
            visible: !settings.uiSimple && browseModeCombo.currentValue === "search"
            enabled: !settings.searchValidator.checking
            onClicked: settings.searchValidator.testSearch()
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: browseModeCombo.currentValue === "search" && settings.searchValidator.statusText !== ""
            text: settings.searchValidator.statusText
        }

        QtControls2.CheckBox {
            id: wallpaperOfDayCheck

            Kirigami.FormData.label: i18n("Wallpaper of the day:")
            text: i18n("Use today's Wallhaven toplist (overrides sorting)")
            visible: browseModeCombo.currentValue === "search" && settings.fieldVisible(["toplist", "daily", "wotd"])
        }

        QtControls2.SpinBox {
            id: favoritesRefreshSpin

            Kirigami.FormData.label: i18n("Favorites refresh (min):")
            from: 0
            to: 1440
            visible: browseModeCombo.currentValue === "favorites" && settings.fieldVisible(["favorites", "refresh"])
        }

        QtControls2.TextField {
            id: collectionUserField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Collection user:")
            placeholderText: i18n("Username for collection/favorites override")
            visible: browseModeCombo.currentValue !== "search" && browseModeCombo.currentValue !== "playlist" && browseModeCombo.currentValue !== "similar"
                && settings.rowVisible(["collection", "user", "favorites"])
        }

        QtControls2.TextField {
            id: collectionIdField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Collection ID:")
            visible: browseModeCombo.currentValue === "collection" && settings.rowVisible(["collection", "id"])
        }

        QtControls2.TextField {
            id: collectionUrlField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Collection URL:")
            placeholderText: i18n("https://wallhaven.cc/collections/user/12345")
            visible: browseModeCombo.currentValue === "collection" && settings.rowVisible(["collection", "url", "share"])
            text: settings.collectionUrlFieldText
            onTextChanged: settings.collectionUrlFieldText = text
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Apply URL:")
            text: i18n("Parse collection URL")
            visible: browseModeCombo.currentValue === "collection" && settings.rowVisible(["collection", "url", "share"])
            enabled: collectionUrlField.text.trim() !== ""
            onClicked: settings.collectionsLoader.applyShareUrl(collectionUrlField.text.trim())
        }

        QtControls2.Button {
            id: loadCollectionsButton

            Kirigami.FormData.label: i18n("Collections:")
            text: settings.collectionsLoader.loading ? i18n("Loading…") : i18n("Load collections")
            visible: browseModeCombo.currentValue === "collection" && settings.rowVisible(["collection", "load", "browse"])
            enabled: !settings.collectionsLoader.loading
                && (settings.effectiveApiKey !== "" || collectionUserField.text.trim() !== "")
            onClicked: settings.collectionsLoader.refresh()
        }

        QtControls2.TextField {
            id: collectionFilterField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Filter collections:")
            placeholderText: i18n("Filter by name, id, or username")
            visible: browseModeCombo.currentValue === "collection" && settings.collectionsLoader.allEntries.length > 0
                && settings.rowVisible(["collection", "filter", "search", "find"])
            onTextChanged: {
                settings.collectionSearchQuery = text.trim();
                settings.collectionsLoader.applyFilter();
            }
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: browseModeCombo.currentValue === "collection" && settings.rowVisible(["collection"])
            text: i18n("With an API key, loads your collections. Or enter a username / paste a collection URL to browse public collections, then filter by name.")
        }

        QtControls2.ComboBox {
            id: collectionPickerCombo

            Kirigami.FormData.label: i18n("Pick collection:")
            textRole: "display"
            visible: browseModeCombo.currentValue === "collection" && settings.collectionsLoader.entries.length > 0
                && settings.rowVisible(["collection", "pick"])
            model: settings.collectionsLoader.entries
            onActivated: settings.collectionsLoader.applySelection(currentIndex)
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: browseModeCombo.currentValue === "collection" && settings.collectionsLoader.errorText !== ""
                && settings.rowVisible(["collection"])
            text: settings.collectionsLoader.errorText
        }

        QtControls2.CheckBox {
            id: collectionRotationCheck

            Kirigami.FormData.label: i18n("Rotate collections:")
            text: i18n("Cycle through multiple collections on each advance")
            visible: browseModeCombo.currentValue === "collection" && settings.rowVisible(["collection", "rotate"])
        }

        QtControls2.TextArea {
            id: collectionRotationField
            Layout.maximumWidth: settings.helpTextWidth
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: TextEdit.Wrap

            Kirigami.FormData.label: i18n("Collection list:")
            placeholderText: i18n("username/id per line (optional # label)")
            visible: browseModeCombo.currentValue === "collection" && settings.rowVisible(["collection", "rotate", "list"])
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
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Local folder:")
            placeholderText: i18n("/home/you/Pictures/Wallpapers")
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "folder", "path"])
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            text: i18n("Browse…")
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "folder", "path", "browse"])
            onClicked: settings.localFolderDialog.open()
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "folder"])
            text: i18n("Cycles JPG/PNG/WebP files under this folder (home directory only). No Wallhaven network requests.")
        }

        QtControls2.SpinBox {
            id: localFolderDepthSpin
            Kirigami.FormData.label: i18n("Folder depth:")
            from: 0
            to: 8
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "folder", "depth"])
        }

        QtControls2.TextField {
            id: localFolderExcludeField
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Exclude paths:")
            placeholderText: i18n("thumbnails, .git, Screenshots")
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "folder", "exclude"])
        }

        QtControls2.TextField {
            id: localPlaylistNameField
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Save playlist as:")
            placeholderText: i18n("Desktop Art")
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "playlist", "folder"])
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            text: i18n("Save local playlist")
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "playlist", "folder"])
            enabled: localPlaylistNameField.text.trim() !== "" && localFolderField.text.trim() !== ""
            onClicked: settings.saveCurrentLocalPlaylist()
        }

        QtControls2.ComboBox {
            id: localPlaylistCombo
            Kirigami.FormData.label: i18n("Local playlists:")
            textRole: "name"
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "playlist", "folder"])
            model: settings.currentLocalPlaylists()
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            text: i18n("Apply local playlist")
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "playlist", "folder"])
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
            Kirigami.FormData.label: " "
            text: i18n("Delete local playlist")
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "playlist", "folder"])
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

            Kirigami.FormData.label: i18n("Local sorting:")
            visible: browseModeCombo.currentValue === "local" && settings.rowVisible(["local", "sorting"])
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
            visible: settings.settingsFilter === ""
        }

        QtControls2.ComboBox {
            id: sortingsCombo

            Kirigami.FormData.label: i18n("API sorting:")
            textRole: "label"
            valueRole: "value"
            visible: !settings.uiSimple && browseModeCombo.currentValue === "search"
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
            visible: browseModeCombo.currentValue === "search" && !settings.uiSimple && sortingsCombo.currentValue === "toplist"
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
            visible: !settings.uiSimple && browseModeCombo.currentValue === "search"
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
            visible: settings.settingsFilter === ""
        }

        QtControls2.TextField {
            id: savedSearchNameField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Saved search:")
            visible: settings.rowVisible(["saved", "search", "history"])
            placeholderText: i18n("Name for current search")
            text: settings.savedSearchNameFieldText
            onTextChanged: settings.savedSearchNameFieldText = text
        }

        QtControls2.Button {
            Kirigami.FormData.label: " "
            visible: settings.rowVisible(["saved", "search"])
            text: i18n("Save current search")
            enabled: settings.liveWallpaper !== null
            onClicked: {
                if (settings.liveWallpaper && settings.liveWallpaper.saveCurrentAsSavedSearch)
                    settings.liveWallpaper.saveCurrentAsSavedSearch(savedSearchNameField.text);
            }
        }

        QtControls2.TextField {
            id: presetNameField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Preset name:")
            placeholderText: i18n("e.g. Anime night")
            visible: settings.searchFilters
        }

        QtControls2.ComboBox {
            id: presetCombo

            Kirigami.FormData.label: i18n("Saved presets:")
            textRole: "name"
            visible: settings.searchFilters
            model: settings.currentPresets()
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Save preset:")
            text: i18n("Save current search")
            visible: settings.searchFilters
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

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Apply preset:")
            text: i18n("Apply selected preset")
            visible: settings.searchFilters
            enabled: presetCombo.currentIndex >= 0
            onClicked: settings.applySearchPreset(settings.currentPresets()[presetCombo.currentIndex])
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Delete preset:")
            text: i18n("Delete selected preset")
            visible: settings.searchFilters
            enabled: presetCombo.currentIndex >= 0
            onClicked: {
                var presets = settings.currentPresets().slice();
                presets.splice(presetCombo.currentIndex, 1);
                settings.persistPresets(presets);
                presetCombo.currentIndex = -1;
            }
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Share preset:")
            text: i18n("Copy preset share URL")
            visible: settings.searchFilters
            enabled: presetCombo.currentIndex >= 0
            onClicked: settings.shareSelectedPresetUrl()
        }

        QtControls2.TextField {
            id: presetUrlField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Preset URL:")
            placeholderText: i18n("wallhaven://preset/… or https://…/preset.json")
            visible: settings.searchFilters
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Import URL:")
            text: i18n("Import preset from URL")
            visible: settings.searchFilters
            enabled: presetUrlField.text.trim() !== "" && settings.liveWallpaper !== null
            onClicked: settings.importPresetFromUrlField()
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: settings.searchFilters
            text: i18n("Accepts wallhaven:// share links or raw JSON from https (GitHub raw, gist, pastebin, etc.).")
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Import curated:")
            text: i18n("Import curated presets")
            visible: settings.searchFilters
            onClicked: settings.importCuratedPresets()
        }

        QtControls2.Button {
            Kirigami.FormData.label: i18n("Import community:")
            text: i18n("Import community presets")
            visible: settings.searchFilters
            onClicked: settings.importCommunityPresets()
        }

        QtControls2.Label {
            Kirigami.FormData.label: i18n("Preset browser:")
            visible: settings.searchFilters
            text: i18n("Bundled packs (one-click import):")
        }

        QtControls2.TextField {
            id: presetBrowserFilterField
            Layout.maximumWidth: settings.helpTextWidth
            Kirigami.FormData.label: i18n("Find preset:")
            placeholderText: i18n("name or search words")
            visible: settings.searchFilters
            text: settings.presetBrowserFilter
            onTextChanged: settings.presetBrowserFilter = text
        }

        Flow {
            Layout.preferredWidth: settings.helpTextWidth
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            visible: settings.searchFilters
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
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: settings.searchFilters && settings.importExportStatus.text !== ""
            text: settings.importExportStatus.text
        }

        Kirigami.Separator {
            Kirigami.FormData.label: i18n("Automatic search changes")
            Kirigami.FormData.isSection: true
            visible: settings.settingsFilter === ""
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Time-of-day searches apply in Search mode only (6am–8pm day, otherwise night).")
        }

        QtControls2.CheckBox {
            id: timeOfDayCheck

            Kirigami.FormData.label: i18n("Time of day:")
            visible: settings.advancedVisible(["time", "day"])
            text: i18n("Use separate day/night searches")
        }

        QtControls2.TextField {
            id: daySearchField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Day search:")
            visible: settings.advancedVisible(["day", "search"])
            placeholderText: i18n("6am–8pm")
            enabled: timeOfDayCheck.checked
        }

        QtControls2.TextField {
            id: nightSearchField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Night search:")
            visible: settings.advancedVisible(["night", "search"])
            placeholderText: i18n("8pm–6am")
            enabled: timeOfDayCheck.checked
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Weekday/weekend searches apply in Search mode when time-of-day is disabled.")
        }

        QtControls2.CheckBox {
            id: scheduleCheck

            Kirigami.FormData.label: i18n("Week schedule:")
            visible: settings.advancedVisible(["week", "schedule"])
            text: i18n("Use separate weekday/weekend searches")
            enabled: !timeOfDayCheck.checked
        }

        QtControls2.TextField {
            id: weekdaySearchField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Weekday search:")
            visible: settings.advancedVisible(["weekday", "search"])
            placeholderText: i18n("Mon–Fri")
            enabled: scheduleCheck.checked && !timeOfDayCheck.checked
        }

        QtControls2.TextField {
            id: weekendSearchField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Weekend search:")
            visible: settings.advancedVisible(["weekend", "search"])
            placeholderText: i18n("Sat–Sun")
            enabled: scheduleCheck.checked && !timeOfDayCheck.checked
        }

        QtControls2.Label {
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("Auto-switch the search on a specific date. One per line: date|search query|optional label. MM-DD repeats every year (birthdays, holidays); YYYY-MM-DD fires once.")
        }

        QtControls2.TextArea {
            id: timeCapsuleField
            Layout.maximumWidth: settings.helpTextWidth
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: TextEdit.Wrap

            Kirigami.FormData.label: i18n("Time capsules:")
            visible: settings.advancedVisible(["time", "capsules"])
            placeholderText: i18n("12-25|christmas snow|Holiday surprise — 2026-09-01|back to school city")
            text: settings.timeCapsuleText()
            Binding on text {
                when: !timeCapsuleField.activeFocus
                value: settings.timeCapsuleText()
            }
            onEditingFinished: settings.persistTimeCapsules(text)
        }

        QtControls2.CheckBox {
            id: weightedSearchesCheck

            Kirigami.FormData.label: i18n("Weighted searches:")
            visible: settings.advancedVisible(["weighted", "searches", "mix"])
            enabled: !timeOfDayCheck.checked && !scheduleCheck.checked
            text: i18n("Mix several searches instead of using one")
        }

        QtControls2.TextArea {
            id: weightedSearchesField
            Layout.maximumWidth: settings.helpTextWidth
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: TextEdit.Wrap

            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            visible: weightedSearchesCheck.checked && settings.advancedVisible(["weighted", "searches", "mix"])
            enabled: weightedSearchesCheck.enabled
            placeholderText: "70|landscape\n30|space"
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: weightedSearchesField.visible
            text: i18n("One per line: weight|search. 70 and 30 show about 70% and 30%. Search mode only; day/night and weekday searches take priority, and starting a search from the panel turns this off.")
        }

        QtControls2.CheckBox {
            id: weatherReactiveCheck

            Kirigami.FormData.label: i18n("Weather-reactive search:")
            visible: settings.advancedVisible(["weather", "reactive", "search"])
            text: i18n("Bias search toward rain/snow/storm tags matching local weather")
        }

        QtControls2.TextField {
            id: weatherLocationField
            Layout.maximumWidth: settings.helpTextWidth

            Kirigami.FormData.label: i18n("Weather location:")
            visible: settings.advancedVisible(["weather", "location"])
            placeholderText: i18n("City name, or \"lat,lon\"")
            enabled: weatherReactiveCheck.checked
        }

        QtControls2.Label {
            Kirigami.FormData.label: " "
            Layout.fillWidth: true
            Layout.preferredWidth: settings.helpTextWidth
            wrapMode: Text.WordWrap
            opacity: 0.7
            visible: weatherReactiveCheck.checked
            text: i18n("Uses the free Open-Meteo API (no key required); location is geocoded once and cached.")
        }
    }

}
