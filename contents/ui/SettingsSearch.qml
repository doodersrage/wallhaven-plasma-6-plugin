import QtQuick
import org.kde.kirigami as Kirigami
import "../code/wallhaven.js" as Wallhaven

// Searches one settings form (config.qml creates one of these per tab).
//
// Rows do not opt in. Everything from the form's first section heading on is
// searched by what the user can read, in their language: label, text,
// placeholder, menu choices, help text below the control, section title. A row
// may add `readonly property string searchTerms` (synonyms, English words, or
// the names of controls inside a layout).
//
// This object alone sets `visible` on the rows, from two questions:
//   - does it apply right now?   the row's `readonly property bool applies`
//   - does it match the search?  answered here
// Rows must not set `visible` themselves, and nothing may read a row's
// `visible`: it is also false in every tab that is not open. For that reason
// the Binding below is always on. One that only hides, and restores the old
// value after the search, restores "false" for every row of the closed tabs.
QtObject {
    id: finder

    required property Item form
    required property string query
    // Matching options that apply right now.
    property int matches: 0

    property var sections: []

    property Component rowComponent: Component {
        Binding {
            id: shower

            property bool hit: true

            property: "visible"
            value: hit && finder.applies(shower.target)
        }
    }

    function applies(item) {
        return !item || item.applies === undefined || !!item.applies;
    }

    function readableText(item) {
        var out = [item.Kirigami.FormData.label, item.searchTerms];
        if (item.placeholderText !== undefined) {
            // Not `text`: that is what the user typed, not a name.
            out.push(item.placeholderText);
        } else if (typeof item.text === "string") {
            out.push(item.text);
        }
        if (item.textRole === "label" && item.model) {
            // Not always a JS array here (Array.isArray is false), but indexable.
            for (var i = 0; i < item.model.length; i++) {
                out.push(item.model[i].label);
            }
        }
        return out.filter(function(part) { return !!part; }).join(" ");
    }

    function build() {
        var found = [];
        var children = form.children;
        for (var i = 0; i < children.length; i++) {
            var item = children[i];
            var data = item.Kirigami.FormData;
            if (data.isSection) {
                found.push({ item: item, shower: rowComponent.createObject(finder, { target: item }), groups: [] });
                continue;
            }
            if (!found.length) {
                // FormLayout's own items, and anything above the first heading.
                continue;
            }
            var groups = found[found.length - 1].groups;
            // Rows without a label of their own belong to the control above them.
            if (!groups.length || String(data.label).trim() !== "") {
                groups.push([]);
            }
            groups[groups.length - 1].push({
                item: item, shower: rowComponent.createObject(finder, { target: item }),
            });
            if (item.appliesChanged) {
                item.appliesChanged.connect(finder.schedule);
            }
        }
        sections = found;
        update();
    }

    function schedule() {
        Qt.callLater(update);
    }

    function update() {
        var count = 0;
        sections.forEach(function(section) {
            var title = section.item.Kirigami.FormData.label;
            var sectionShown = false;
            section.groups.forEach(function(group) {
                var hit = !query || Wallhaven.settingsSearchMatches(
                    title + " " + group.map(function(row) { return readableText(row.item); }).join(" "), query);
                var shown = hit && group.some(function(row) { return applies(row.item); });
                group.forEach(function(row) { row.shower.hit = hit; });
                if (shown) {
                    sectionShown = true;
                    count++;
                }
            });
            // Also hides headings left with nothing below them, search or not.
            section.shower.hit = sectionShown;
        });
        matches = count;
    }

    onQueryChanged: schedule()
    Component.onCompleted: build()
}
