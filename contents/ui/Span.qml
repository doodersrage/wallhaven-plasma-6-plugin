import QtQuick
import QtQuick.Window
import "../code/wallhaven.js" as Wallhaven

// One wallpaper across all screens. Every screen loads the same image at the
// size of the whole desktop and shows its own part of it (see the Image
// geometry in main.qml). The top-left screen picks the wallpapers and announces
// them on the control bus; the others follow.
//
// A screen only takes part while it hears from its peers. Without the helper,
// or with the option on for a single screen, it stays a normal wallpaper
// instead of showing a slice of an image nobody else shows.
Item {
    id: span

    required property var host     // wallpaper root (main.qml)
    required property var engine
    required property var dbus     // DBusHelper
    readonly property var cfg: host.cfg

    readonly property string screenName: String(Screen.name || "")
    readonly property var layout: {
        if (!cfg.SpanScreens || !cfg.ControlBusEnabled) {
            return null;
        }
        var list = [];
        var screens = Qt.application.screens;
        for (var i = 0; i < screens.length; i++) {
            list.push({
                name: screens[i].name,
                x: screens[i].virtualX, y: screens[i].virtualY,
                width: screens[i].width, height: screens[i].height,
            });
        }
        return Wallhaven.spanLayout(list, span.screenName);
    }
    readonly property bool leading: !!layout && layout.leader === screenName
    property bool linked: false
    readonly property bool active: !!layout && linked
    readonly property bool following: active && !leading

    property double lastPeerMs: 0
    property double lastNextMs: 0
    // {id, url}: announced by us (leader) or to us (follower).
    property var current: null

    readonly property int heartbeatMs: 60000
    readonly property int timeoutMs: 150000

    function send(cmd, query) {
        dbus.wallhavenMessage("CommandWithQuery", "sss", [cmd, query, "span"]);
    }

    // Leader: call with the source of every wallpaper put on screen.
    function announce(id, url) {
        if (!layout || !leading || !url) {
            return;
        }
        current = { id: String(id || ""), url: String(url) };
        send("spanshow", JSON.stringify(current));
    }

    function beat() {
        if (!layout) {
            return;
        }
        if (linked && Date.now() - lastPeerMs > timeoutMs) {
            host.logDebug("Span: no word from the other screens; back to separate wallpapers");
            linked = false;
        }
        if (!leading) {
            send("spanhello", screenName);
        } else if (current) {
            send("spanshow", JSON.stringify(current));
        }
    }

    function heardPeer() {
        lastPeerMs = Date.now();
        linked = true;
    }

    function showCurrent() {
        if (current) {
            engine.showSpanWallpaper(current.id, current.url);
        }
    }

    // A follower was asked for the next wallpaper; the leader decides.
    function requestNext() {
        send("spannext", screenName);
    }

    function handle(cmd, query) {
        if (!layout) {
            return;
        }
        if (leading) {
            if (cmd === "spanhello" && query !== screenName) {
                var wasLinked = linked;
                heardPeer();
                // Only answer a newcomer; the heartbeat covers everyone else.
                if (!wasLinked && current) {
                    send("spanshow", JSON.stringify(current));
                }
            } else if (cmd === "spannext" && Date.now() - lastNextMs > 1500) {
                // "Next" for all screens reaches us directly as well as through
                // each follower; advance once.
                engine.skipForward(false);
            }
            return;
        }
        if (cmd !== "spanshow") {
            return;
        }
        var msg = Wallhaven.parseSpanMessage(query);
        if (!msg) {
            return;
        }
        var wasFollowing = following;
        var changed = !current || current.url !== msg.url || host.currentWallpaperId !== msg.id;
        current = msg;
        heardPeer();
        if (!wasFollowing) {
            // Drop whatever this screen was loading on its own.
            engine.stopRetries();
            engine.invalidateRequests();
            engine.endBusy();
            send("spanhello", screenName);
        }
        if (changed || !wasFollowing) {
            showCurrent();
        }
    }

    onLayoutChanged: {
        if (!layout) {
            linked = false;
            current = null;
        } else {
            beatTimer.fast = 10;
        }
    }

    Timer {
        id: beatTimer
        property int fast: 10
        // Every 3 s until linked (a few tries), then a slow heartbeat.
        interval: !span.linked && fast > 0 ? 3000 : span.heartbeatMs
        running: !!span.layout && span.host._configured
        repeat: true
        onTriggered: {
            if (fast > 0) {
                fast--;
            }
            span.beat();
        }
    }
}
