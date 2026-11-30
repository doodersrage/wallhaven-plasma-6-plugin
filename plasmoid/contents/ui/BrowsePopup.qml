import QtQuick
import QtQuick.Controls as QtControls2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Visual search: a grid of thumbnails for a query. Picking one shows that
// wallpaper without changing the saved search. Requests are only made when the
// user asks (open, "More"), which keeps well under Wallhaven's rate limit.
QtControls2.Popup {
    id: popup

    property bool sketchy: false
    property string query: ""
    property int page: 0
    property int lastPage: 0
    property string message: ""
    property bool busy: false
    property int requestSerial: 0
    readonly property alias count: results.count
    property string apiBase: "https://wallhaven.cc/api/v1/search"

    signal picked(string wallpaperId)

    height: Kirigami.Units.gridUnit * 18
    padding: Kirigami.Units.smallSpacing
    focus: true
    closePolicy: QtControls2.Popup.CloseOnEscape | QtControls2.Popup.CloseOnPressOutside
    onClosed: {
        // Ignore a reply that arrives after closing, and free the thumbnails.
        requestSerial++;
        busy = false;
        results.clear();
    }

    function search(text) {
        requestSerial++;
        busy = false;
        query = text;
        page = 0;
        lastPage = 0;
        results.clear();
        popup.open();
        loadMore();
    }

    function loadMore() {
        if (busy || !query) {
            return;
        }
        busy = true;
        message = "";
        var serial = ++requestSerial;
        var wanted = page + 1;
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || serial !== popup.requestSerial) {
                return;
            }
            popup.busy = false;
            if (xhr.status === 429) {
                popup.message = i18n("Too many requests. Wait a minute and try again.");
                return;
            }
            var reply = null;
            try {
                reply = xhr.status === 200 ? JSON.parse(xhr.responseText) : null;
            } catch (e) {
                reply = null;
            }
            if (!reply || !reply.data) {
                popup.message = i18n("Could not reach Wallhaven.");
                return;
            }
            popup.page = wanted;
            popup.lastPage = reply.meta ? Number(reply.meta.last_page) || 0 : 0;
            for (var i = 0; i < reply.data.length; i++) {
                var item = reply.data[i];
                if (item && item.id && item.thumbs) {
                    results.append({
                        wallpaperId: String(item.id),
                        thumb: String(item.thumbs.small || item.thumbs.large || ""),
                        resolution: String(item.resolution || ""),
                    });
                }
            }
            if (!results.count) {
                popup.message = i18n("No wallpapers found.");
            }
        };
        xhr.open("GET", apiBase + "?q=" + encodeURIComponent(query)
            + "&purity=" + (sketchy ? "110" : "100") + "&sorting=relevance&page=" + wanted);
        xhr.send();
    }

    ListModel {
        id: results
    }

    contentItem: ColumnLayout {
        GridView {
            id: grid
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: results
            cellWidth: Math.floor(width / Math.max(2, Math.floor(width / (Kirigami.Units.gridUnit * 7))))
            cellHeight: Math.round(grid.cellWidth * 0.62)
            QtControls2.ScrollBar.vertical: QtControls2.ScrollBar {}

            delegate: QtControls2.AbstractButton {
                id: cell
                required property string wallpaperId
                required property string thumb
                required property string resolution

                width: grid.cellWidth
                height: grid.cellHeight
                padding: 2
                Accessible.name: i18n("Show wallpaper #%1", cell.wallpaperId)
                QtControls2.ToolTip.visible: hovered
                QtControls2.ToolTip.text: "#" + cell.wallpaperId + " · " + cell.resolution
                onClicked: {
                    popup.picked(cell.wallpaperId);
                    popup.close();
                }

                contentItem: Image {
                    source: cell.thumb
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 300
                    opacity: cell.hovered || cell.activeFocus ? 1 : 0.85
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true

            QtControls2.Label {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: popup.busy ? i18n("Loading…") : popup.message
            }

            QtControls2.Button {
                text: i18n("More")
                visible: popup.page > 0 && popup.page < popup.lastPage
                enabled: !popup.busy
                onClicked: popup.loadMore()
            }
        }
    }
}
