#!/usr/bin/env python3
"""Headless runtime test: load the real wallpaper and plasmoid QML.

Static checks cannot tell whether the QML actually loads (the Control plasmoid
was dead for many releases behind one stray brace). This test runs both
main.qml files in a small Qt host (tests/qml-host.py) on the offscreen platform,
against the real wallhaven-dbus.py on a private session bus, and drives them
the way the CLI/plasmoid do.

Hermetic by construction: throwaway HOME and cache, fake kwallet-query /
kwriteconfig6 / kreadconfig6 on PATH, a fake org.freedesktop.ScreenSaver, the
slideshow in offline (cache-only) mode and HTTP(S) pointed at a dead proxy.
Only the Plasma host types that plasmashell alone can create are stubbed
(tests/qml-stubs); everything else is the real module, and the wallpaper's
configuration is a real QQmlPropertyMap like Plasma's.

Skips (exit 0) when PyQt6/PySide6 or the Plasma QML modules are not installed;
set WALLHAVEN_REQUIRE_QML_RUNTIME=1 to make that a failure instead.
"""

from __future__ import annotations

import json
import os
import re
import shutil
import stat
import struct
import subprocess
import sys
import tempfile
import threading
import time
import unittest
import warnings
import xml.etree.ElementTree as ET
import zlib
from pathlib import Path

warnings.filterwarnings("ignore", category=DeprecationWarning)

ROOT = Path(__file__).resolve().parents[1]
SERVICE = ROOT / "tools" / "wallhaven-dbus.py"
STUBS = ROOT / "tests" / "qml-stubs"
BUS_NAME = "org.robertsm.Wallhaven"
IFACE = "org.robertsm.Wallhaven"
API_KEY = "Zx9TestKeyNeverReal0123456789abcd"
CACHE_IDS = ["aaa111", "bbb222", "ccc333", "ddd444"]
NAMESPACE = "testscreen"
KCFG_NS = "{http://www.kde.org/standards/kcfg/1.0}"

# Anything matching this in the QML log is a broken reference or failed load.
QML_ERROR_RE = re.compile(
    r"ReferenceError|TypeError|SyntaxError|is not a function|is not defined|is not a type"
    r"|Unable to assign|Cannot assign|Cannot read property|Cannot call method"
    r"|module \".*\" is not installed|failed to load component|Binding loop"
    r"|non-existent property|Invalid alias|is not available|HARNESS-LOAD-ERROR",
)
# Expected noise that is not a defect of the plugin under test.
QML_IGNORE_RE = re.compile(
    r"BusSignals-unavailable-on-purpose"
    r"|QStandardPaths: wrong permissions"
    r"|kf\.notifications|KNotification|org\.freedesktop\.Notifications"
    r"|Could not find the Plasmoid for|QFont::|qt\.qpa\.|libEGL|MESA|kf\.kirigami"
    r"|Wallhaven D-Bus call failed: (Upscale|RunArgv)",
)


def find_host_python() -> str:
    """A Python that can host QML (PyQt6 or PySide6): this one, else the system one."""
    for cand in (sys.executable, "/usr/bin/python3"):
        if not cand or not os.path.exists(cand):
            continue
        probe = "import importlib.util as u, sys; sys.exit(0 if (u.find_spec('PyQt6') or u.find_spec('PySide6')) else 1)"
        if subprocess.call([cand, "-c", probe], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) == 0:
            return cand
    return ""


def find_qml_module(name: str) -> bool:
    rel = name.replace(".", "/")
    for base in (
        "/usr/lib/qt6/qml", "/usr/lib64/qt6/qml", "/usr/lib/x86_64-linux-gnu/qt6/qml",
        "/usr/lib/aarch64-linux-gnu/qt6/qml",
    ):
        if os.path.isdir(os.path.join(base, rel)):
            return True
    return False


QML_HOST = ROOT / "tests" / "qml-host.py"
QML_HOST_PYTHON = find_host_python()
REQUIRED_MODULES = ("org.kde.plasma.workspace.dbus", "org.kde.kirigami", "org.kde.notification", "org.kde.plasma.core")

PRIVATE_BUS_CONFIG = """<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>session</type>
  <listen>unix:tmpdir=/tmp</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
"""

if os.environ.get("WALLHAVEN_TEST_PRIVATE_BUS") != "1":
    missing = [m for m in REQUIRED_MODULES if not find_qml_module(m)]
    if not QML_HOST_PYTHON or missing or not shutil.which("dbus-run-session"):
        why = ("PyQt6/PySide6" if not QML_HOST_PYTHON
               else "QML modules: " + ", ".join(missing) if missing else "dbus-run-session")
        if os.environ.get("WALLHAVEN_REQUIRE_QML_RUNTIME") == "1":
            print(f"FAIL: QML runtime test cannot run (missing {why})", file=sys.stderr)
            sys.exit(1)
        print(f"SKIP: QML runtime test (missing {why})")
        sys.exit(0)
    env = dict(os.environ, WALLHAVEN_TEST_PRIVATE_BUS="1")
    # No service directories: nothing installed on this machine (the real
    # wallhaven-dbus.py, gvfs, ...) may be activated onto the private bus.
    with tempfile.NamedTemporaryFile("w", suffix=".conf", prefix="wallhaven-test-bus-") as bus_conf:
        bus_conf.write(PRIVATE_BUS_CONFIG)
        bus_conf.flush()
        sys.exit(subprocess.call(
            ["dbus-run-session", f"--config-file={bus_conf.name}", "--", sys.executable, __file__, *sys.argv[1:]],
            env=env,
        ))

import dbus  # noqa: E402
import dbus.service  # noqa: E402
from dbus.mainloop.glib import DBusGMainLoop  # noqa: E402
from gi.repository import GLib  # noqa: E402

FAKE_KWALLET = """#!/usr/bin/env bash
echo "kwallet-query $*" >> "$FAKE_BIN_LOG"
store="$FAKE_STATE/wallet-$2"
if [[ "$1" == "-w" ]]; then
    cat > "$store"
elif [[ -f "$store" ]]; then
    cat "$store"
else
    echo "Failed to read entry $2 value from the $6 wallet."
    exit 1
fi
"""
FAKE_KWRITECONFIG = """#!/usr/bin/env bash
echo "kwriteconfig6 $*" >> "$FAKE_BIN_LOG"
key=""; groups=""; file=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --file) file="$2"; shift 2 ;;
        --group) groups="$groups/$2"; shift 2 ;;
        --key) key="$2"; shift 2 ;;
        *) value="$1"; shift ;;
    esac
done
mkdir -p "$FAKE_STATE/kconfig/$file$groups"
printf '%s' "$value" > "$FAKE_STATE/kconfig/$file$groups/$key"
"""
FAKE_KREADCONFIG = """#!/usr/bin/env bash
key=""; groups=""; file=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --file) file="$2"; shift 2 ;;
        --group) groups="$groups/$2"; shift 2 ;;
        --key) key="$2"; shift 2 ;;
        *) shift ;;
    esac
done
cat "$FAKE_STATE/kconfig/$file$groups/$key" 2>/dev/null || true
"""
# Anything else the plugin might launch must not reach the real desktop.
FAKE_NOOP = """#!/usr/bin/env bash
echo "$(basename "$0") $*" >> "$FAKE_BIN_LOG"
"""


def png_bytes(width: int, height: int, rgb: tuple[int, int, int]) -> bytes:
    """A tiny solid-colour PNG (Qt sniffs the format, so a .jpg name is fine)."""

    def chunk(tag: bytes, data: bytes) -> bytes:
        body = tag + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    row = b"\x00" + bytes(rgb) * width
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(row * height))
        + chunk(b"IEND", b"")
    )


def kcfg_defaults(kcfg: Path) -> dict:
    """{key: typed default} for every entry of a kcfg file."""
    out: dict = {}
    for entry in ET.parse(kcfg).getroot().iter(f"{KCFG_NS}entry"):
        default = entry.find(f"{KCFG_NS}default")
        raw = (default.text if default is not None else "") or ""
        kind = entry.attrib.get("type", "String").lower()
        if kind == "bool":
            out[entry.attrib["name"]] = raw.strip().lower() == "true"
        elif kind in ("int", "uint"):
            out[entry.attrib["name"]] = int(raw or 0)
        elif kind == "double":
            out[entry.attrib["name"]] = float(raw or 0)
        else:
            out[entry.attrib["name"]] = raw
    return out


WALLPAPER_HARNESS = """import QtQuick
import QtQuick.Window

Window {
    id: win
    visible: true
    width: 1280
    height: 720

    Loader {
        id: loader
        anchors.fill: parent
        source: "%(main_url)s"
        onStatusChanged: {
            if (status === Loader.Error)
                console.log("HARNESS-LOAD-ERROR");
            else if (status === Loader.Ready)
                console.log("HARNESS-READY");
        }
    }

    property double lastCallTs: 0

    // Test hook: run `fn(args...)` on the wallpaper root when the call file changes.
    function pollCalls() {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "%(call_url)s");
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || !xhr.responseText)
                return;
            var call = null;
            try { call = JSON.parse(xhr.responseText); } catch (e) { return; }
            if (!call || !(call.ts > win.lastCallTs))
                return;
            win.lastCallTs = call.ts;
            var w = loader.item;
            var result = null;
            try {
                var args = call.args || [];
                if (call.fn === "__config") {
                    // Write settings the way the settings dialog's Apply does.
                    for (var key in args[0])
                        w.configuration[key] = args[0][key];
                    console.log("HARNESS-CALL " + call.ts + " null");
                    return;
                }
                if (call.fn === "__get") {
                    // Read settings back, as the next plasmashell start would load them.
                    var out = {};
                    for (var i = 0; i < args.length; i++)
                        out[args[i]] = w.configuration[args[i]];
                    console.log("HARNESS-CALL " + call.ts + " " + JSON.stringify(out));
                    return;
                }
                if (call.fn === "__set") {
                    w[args[0]] = args[1];
                    console.log("HARNESS-CALL " + call.ts + " null");
                    return;
                }
                if (call.withCallback)
                    args = args.concat([function(v) { console.log("HARNESS-CALLBACK " + call.ts + " " + JSON.stringify(v === undefined ? null : v)); }]);
                result = w[call.fn].apply(w, args);
                console.log("HARNESS-CALL " + call.ts + " " + JSON.stringify(result === undefined ? null : result));
            } catch (err) {
                console.log("HARNESS-CALL-ERROR " + call.ts + " " + err);
            }
        };
        xhr.send();
    }

    Timer {
        interval: 200
        running: loader.status === Loader.Ready
        repeat: true
        onTriggered: {
            win.pollCalls();
            var w = loader.item;
            console.log("HARNESS-STATE " + JSON.stringify({
                configApiKey: w.configuration.ApiKey,
                effectiveApiKey: w.effectiveApiKey,
                walletStatus: w.walletStatus,
                useKWallet: w.configuration.UseKWalletForApiKey,
                syncProfiles: w.configuration.SyncProfilesJson,
                busSignalsActive: w.busSignalsActive,
                dbusServiceAvailable: w.dbusServiceAvailable,
                screenLocked: w._screenLocked,
                currentWallpaperId: w.currentWallpaperId,
                currentUrl: w.currentUrl,
                visible: w.wallpaperIsVisible(),
                paused: w.configuration.SlideshowPaused,
                searchText: w.configuration.SearchText,
                statusMessage: w.statusMessage,
                tagFavorites: w.configuration.TagFavoritesJson,
                areaWidth: w.imageAreaWidth,
                spanFollowing: w.spanFollowing,
                capsule: w.capsuleSearch,
                needsReconnect: w._needsReconnectFetch,
                connectivityOnline: w._connectivityOnline,
                apiHealthy: w.apiHealth.healthy,
            }));
        }
    }
}
"""

# The settings dialog next to a running wallpaper, the way the wallpaper KCM
# shows it: wallpaperConfiguration is the config map, liveWallpaper the item.
SETTINGS_HARNESS = """import QtQuick
import QtQuick.Window
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid

Window {
    id: win
    visible: true
    width: 1100
    height: 900

    property var catalog: (%(catalog)s)

    // KLocalizedContext provides this in Plasma; config.qml finds it here.
    function i18n(text) {
        var out = String(catalog[text] || text);
        for (var i = 1; i < arguments.length; i++)
            out = out.split("%%" + i).join(String(arguments[i]));
        return out;
    }

    Loader {
        id: wallpaperLoader
        width: 640
        height: 360
        source: "%(main_url)s"
        onStatusChanged: {
            if (status === Loader.Error) {
                console.log("HARNESS-LOAD-ERROR wallpaper");
            } else if (status === Loader.Ready) {
                Plasmoid.wallpaperGraphicsObject = item;
                dialogLoader.active = true;
            }
        }
    }

    Loader {
        id: dialogLoader
        anchors.fill: parent
        active: false
        source: "%(config_url)s"
        onStatusChanged: {
            if (status === Loader.Error) {
                console.log("HARNESS-LOAD-ERROR settings dialog");
            } else if (status === Loader.Ready) {
                item.wallpaperConfiguration = wallhavenTestConfig;
                console.log("HARNESS-READY");
            }
        }
    }

    property double lastCallTs: 0

    function pollCalls() {
        var xhr = new XMLHttpRequest();
        xhr.open("GET", "%(call_url)s");
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || !xhr.responseText)
                return;
            var call = null;
            try { call = JSON.parse(xhr.responseText); } catch (e) { return; }
            if (!call || !(call.ts > win.lastCallTs))
                return;
            win.lastCallTs = call.ts;
            try {
                var result = null;
                if (call.fn === "__setDialog")
                    dialogLoader.item[call.args[0]] = call.args[1];
                if (call.fn === "__rows") {
                    // Labels of the options on screen, per tab, for a search text.
                    var dlg = dialogLoader.item;
                    if (call.args.length > 0)
                        dlg.searchText = call.args[0];
                    result = { counts: [], tabs: [], headings: [], openTab: -1 };
                    dlg.tabSearches.forEach(function(s) { s.update(); });
                    dlg.showMatchingTab();
                    result.openTab = dlg.currentTab;
                    for (var t = 0; t < dlg.tabSearches.length; t++) {
                        dlg.currentTab = t;
                        var labels = [], heads = [];
                        dlg.tabSearches[t].sections.forEach(function(section) {
                            if (section.item.visible)
                                heads.push(section.item.Kirigami.FormData.label);
                            section.groups.forEach(function(group) {
                                if (group.some(function(row) { return row.item.visible; }))
                                    labels.push(group[0].item.Kirigami.FormData.label);
                            });
                        });
                        result.counts.push(dlg.tabSearches[t].matches);
                        result.tabs.push(labels);
                        result.headings.push(heads);
                    }
                    dlg.currentTab = result.openTab;
                }
                if (call.fn === "__applyPreset")
                    dialogLoader.item.applySearchPreset(call.args[0]);
                if (call.fn === "__currentPreset")
                    result = dialogLoader.item.buildCurrentConfigObject();
                if (call.fn === "__pickSearchType") {
                    var combo = dialogLoader.item.tabSearches[0].form.parent;
                    while (combo && combo.searchTypeCombo === undefined)
                        combo = combo.parent;
                    combo.searchTypeCombo.currentIndex = call.args[0];
                    combo.searchTypeCombo.activated(call.args[0]);
                }
                if (call.fn === "__formWidths") {
                    // Widest FormLayout (hidden tabs included: they share their width).
                    var widest = 0, forms = 0;
                    var visit = function(item) {
                        if (item.twinFormLayouts !== undefined && item.wideMode !== undefined) {
                            forms++;
                            widest = Math.max(widest, item.implicitWidth);
                        }
                        for (var c = 0; c < item.children.length; c++)
                            visit(item.children[c]);
                    };
                    visit(dialogLoader.item);
                    result = { forms: forms, widest: widest };
                }
                if (call.fn === "__toggleAll") {
                    // Plasma reads and writes cfg_* on the root only: each switch must
                    // follow a write there and keep it.
                    var dialog = dialogLoader.item;
                    result = { checked: 0, broken: [] };
                    for (var key in dialog) {
                        if (key.indexOf("cfg_") !== 0 || typeof dialog[key] !== "boolean")
                            continue;
                        var before = dialog[key];
                        dialog[key] = !before;
                        if (dialog[key] !== !before)
                            result.broken.push(key);
                        dialog[key] = before;
                        result.checked++;
                    }
                }
                console.log("HARNESS-CALL " + call.ts + " " + JSON.stringify(result));
            } catch (err) {
                console.log("HARNESS-CALL-ERROR " + call.ts + " " + err);
            }
        };
        xhr.send();
    }

    Timer {
        interval: 200
        running: dialogLoader.status === Loader.Ready
        repeat: true
        onTriggered: {
            win.pollCalls();
            var d = dialogLoader.item;
            var w = wallpaperLoader.item;
            console.log("HARNESS-STATE " + JSON.stringify({
                hasLiveWallpaper: d.liveWallpaper === w,
                dialogEffectiveKey: d.effectiveApiKey,
                dialogApiKeyField: d.cfg_ApiKey,
                wallpaperEffectiveKey: w.effectiveApiKey,
                previewWallpaperId: d.previewWallpaperId,
                useKWalletChecked: d.cfg_UseKWalletForApiKey,
                searchWords: [d.cfg_WeekdaySearch, d.cfg_WeekendSearch, d.cfg_WeightedSearches],
                searchFlags: [d.cfg_TimeOfDayEnabled, d.cfg_ScheduleEnabled, d.cfg_WeightedSearchesEnabled],
                dialogServiceOnline: d.dbusServiceOnline,
                dialogPollCompleted: d.dbusPollCompleted,
            }));
        }
    }
}
"""

PLASMOID_HARNESS = """import QtQuick
import QtQuick.Window

Window {
    id: win
    visible: true
    width: 480
    height: 640

    Loader {
        id: loader
        source: "%(main_url)s"
        onStatusChanged: {
            if (status === Loader.Error)
                console.log("HARNESS-LOAD-ERROR");
            else if (status === Loader.Ready)
                console.log("HARNESS-READY");
        }
    }

    // plasmashell instantiates the representations; do the same here.
    Loader {
        anchors.fill: parent
        active: loader.status === Loader.Ready
        sourceComponent: loader.item ? loader.item.fullRepresentation : null
        onStatusChanged: if (status === Loader.Ready) console.log("HARNESS-FULL-READY")
    }

    Loader {
        active: loader.status === Loader.Ready
        sourceComponent: loader.item ? loader.item.compactRepresentation : null
        onStatusChanged: if (status === Loader.Ready) console.log("HARNESS-COMPACT-READY")
    }

    Timer {
        interval: 200
        running: loader.status === Loader.Ready
        repeat: true
        onTriggered: {
            var p = loader.item;
            console.log("HARNESS-STATE " + JSON.stringify({
                id: p.statusData.id,
                paused: p.statusData.paused,
                dbusOffline: p.dbusOffline,
                signalsActive: p.statusSignalsActive,
                monitors: p.monitorStatuses.length,
            }));
        }
    }
}
"""


class QmlProcess:
    """A running `qml` instance whose log lines are collected as they arrive."""

    def __init__(self, argv: list[str], env: dict) -> None:
        self.lines: list[str] = []
        self.proc = subprocess.Popen(
            argv, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
        )
        self._thread = threading.Thread(target=self._read, daemon=True)
        self._thread.start()

    def _read(self) -> None:
        assert self.proc.stdout is not None
        for line in self.proc.stdout:
            self.lines.append(line.rstrip("\n"))

    def state(self) -> dict:
        for line in reversed(self.lines):
            idx = line.find("HARNESS-STATE ")
            if idx != -1:
                try:
                    return json.loads(line[idx + len("HARNESS-STATE "):])
                except json.JSONDecodeError:
                    continue
        return {}

    def tail(self, count: int = 30) -> str:
        return "\n".join([line for line in self.lines if "HARNESS-STATE" not in line][-count:])

    def has(self, needle: str) -> bool:
        return any(needle in line for line in self.lines)

    def errors(self) -> list[str]:
        return [
            line for line in self.lines
            if QML_ERROR_RE.search(line) and not QML_IGNORE_RE.search(line) and "HARNESS-STATE" not in line
        ]

    def stop(self) -> None:
        if self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self.proc.kill()
        self._thread.join(timeout=2)
        if self.proc.stdout is not None:
            self.proc.stdout.close()


class FakeScreenSaver(dbus.service.Object):
    """org.freedesktop.ScreenSaver on both paths kscreenlocker exports."""

    def __init__(self, bus, path: str) -> None:
        self.active = False
        super().__init__(bus, path)

    @dbus.service.method("org.freedesktop.ScreenSaver", out_signature="b")
    def GetActive(self):  # noqa: N802
        return self.active

    @dbus.service.method("org.freedesktop.ScreenSaver", out_signature="u")
    def GetSessionIdleTime(self):  # noqa: N802
        return dbus.UInt32(0)

    @dbus.service.signal("org.freedesktop.ScreenSaver", signature="b")
    def ActiveChanged(self, active):  # noqa: N802
        pass


class RuntimeBase(unittest.TestCase):
    """Shared sandbox: private bus, fake tools, the real D-Bus service."""

    wallet_key = ""
    config_overrides: dict = {}
    # False: no wallhaven-dbus.py on the bus, as after a KDE Store install.
    start_service = True

    @classmethod
    def setUpClass(cls) -> None:
        DBusGMainLoop(set_as_default=True)
        cls.tmp = Path(tempfile.mkdtemp(prefix="wallhaven-qml-test-"))
        cls.home = cls.tmp / "home"
        cls.cache = cls.home / ".cache" / "plasmashell"
        cls.state_dir = cls.tmp / "state"
        cls.bin = cls.tmp / "bin"
        cls.bin_log = cls.tmp / "bin.log"
        cls.stubs = cls.tmp / "stubs"
        for d in (cls.cache, cls.state_dir, cls.bin, cls.home / ".config"):
            d.mkdir(parents=True)
        for name, body in (
            ("kwallet-query", FAKE_KWALLET), ("kwriteconfig6", FAKE_KWRITECONFIG),
            ("kreadconfig6", FAKE_KREADCONFIG), ("xdg-open", FAKE_NOOP), ("curl", FAKE_NOOP),
            ("plasma-apply-colors", FAKE_NOOP), ("systemsettings", FAKE_NOOP), ("gsettings", FAKE_NOOP),
            ("kscreen-doctor", FAKE_NOOP),
        ):
            path = cls.bin / name
            path.write_text(body, encoding="utf-8")
            path.chmod(path.stat().st_mode | stat.S_IEXEC)
        if cls.wallet_key:
            (cls.state_dir / "wallet-apikey").write_text(cls.wallet_key, encoding="utf-8")

        cls.env = dict(
            os.environ,
            HOME=str(cls.home),
            XDG_CACHE_HOME=str(cls.home / ".cache"),
            XDG_CONFIG_HOME=str(cls.home / ".config"),
            XDG_DATA_HOME=str(cls.home / ".local" / "share"),
            PATH=f"{cls.bin}:{os.environ.get('PATH', '')}",
            FAKE_STATE=str(cls.state_dir),
            FAKE_BIN_LOG=str(cls.bin_log),
            QT_QPA_PLATFORM="offscreen",
            QT_QUICK_BACKEND="software",
            QT_FORCE_STDERR_LOGGING="1",
            QML_XHR_ALLOW_FILE_READ="1",
            # Nothing in this test may reach the network.
            http_proxy="http://127.0.0.1:9", https_proxy="http://127.0.0.1:9",
            HTTP_PROXY="http://127.0.0.1:9", HTTPS_PROXY="http://127.0.0.1:9",
            no_proxy="", NO_PROXY="",
        )
        cls.env.pop("QT_QPA_PLATFORMTHEME", None)
        cls.env.pop("WAYLAND_DISPLAY", None)
        cls.env.pop("DISPLAY", None)

        cls.bus = dbus.SessionBus()
        cls.service = None
        cls.iface = None
        if cls.start_service:
            cls.service = subprocess.Popen(
                [sys.executable, str(SERVICE)], env=cls.env,
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
            )
            deadline = time.time() + 10
            while time.time() < deadline and not cls.bus.name_has_owner(BUS_NAME):
                if cls.service.poll() is not None:
                    raise RuntimeError("service exited early:\n" + (cls.service.stdout.read() or ""))
                time.sleep(0.05)
            cls.iface = dbus.Interface(cls.bus.get_object(BUS_NAME, "/Wallhaven"), IFACE)
        cls._screensaver_name = dbus.service.BusName("org.freedesktop.ScreenSaver", cls.bus)
        cls.screensaver = FakeScreenSaver(cls.bus, "/org/freedesktop/ScreenSaver")
        cls.screensaver_legacy = FakeScreenSaver(cls.bus, "/ScreenSaver")
        cls.qml: QmlProcess | None = None

    @classmethod
    def tearDownClass(cls) -> None:
        if cls.qml is not None:
            cls.qml.stop()
        for saver in (cls.screensaver, cls.screensaver_legacy):
            saver.remove_from_connection()
        del cls._screensaver_name
        if cls.service is not None:
            cls.service.terminate()
            try:
                cls.service.wait(timeout=5)
            except subprocess.TimeoutExpired:
                cls.service.kill()
            if cls.service.stdout is not None:
                cls.service.stdout.close()
        shutil.rmtree(cls.tmp, ignore_errors=True)

    # --- helpers

    @classmethod
    def prepare_stubs(cls) -> None:
        if cls.stubs.exists():
            shutil.rmtree(cls.stubs)
        shutil.copytree(STUBS, cls.stubs)
        config = kcfg_defaults(ROOT / "contents" / "config" / "main.xml")
        unknown = set(cls.config_overrides) - set(config)
        assert not unknown, f"config overrides not in main.xml: {unknown}"
        config.update(cls.config_overrides)
        cls.config_file = cls.tmp / "wallpaper-config.json"
        cls.config_file.write_text(json.dumps(config), encoding="utf-8")

    @classmethod
    def seed_cache(cls) -> None:
        """Four cached wallpapers so the offline slideshow has something to show."""
        colors = [(200, 60, 60), (60, 200, 60), (60, 60, 200), (200, 200, 60)]
        for slot, rgb in enumerate(colors):
            (cls.cache / f"wallhaven-cache-{NAMESPACE}-{slot:02d}.jpg").write_bytes(png_bytes(64, 36, rgb))

    @classmethod
    def cache_index_json(cls) -> str:
        return json.dumps({"ids": CACHE_IDS, "next": 0, "categories": {}, "purities": {}, "dimensions": {}})

    @classmethod
    def start_wallpaper(cls, ui_dir: Path | None = None) -> QmlProcess:
        ui = ui_dir or (ROOT / "contents" / "ui")
        harness = cls.tmp / "wallpaper-harness.qml"
        cls.call_file = cls.tmp / "harness-call.json"
        cls.call_file.write_text("", encoding="utf-8")
        harness.write_text(WALLPAPER_HARNESS % {
            "main_url": (ui / "main.qml").as_uri(),
            "call_url": cls.call_file.as_uri(),
        }, encoding="utf-8")
        cls.qml = QmlProcess(
            [QML_HOST_PYTHON, str(QML_HOST), str(harness), str(cls.stubs), str(cls.config_file)], cls.env,
        )
        return cls.qml

    @staticmethod
    def pump(seconds: float) -> None:
        ctx = GLib.MainContext.default()
        end = time.time() + seconds
        while time.time() < end:
            while ctx.pending():
                ctx.iteration(False)
            time.sleep(0.01)

    def wait_for(self, predicate, timeout: float = 10.0) -> bool:
        end = time.time() + timeout
        while time.time() < end:
            self.pump(0.05)
            try:
                if predicate():
                    return True
            except (KeyError, TypeError, json.JSONDecodeError, OSError):
                pass
        return False

    def status(self) -> dict:
        try:
            return json.loads((self.cache / f"wallhaven-status-{NAMESPACE}.json").read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            return {}

    def call(self, fn: str, *args, with_callback: bool = False, timeout: float = 5.0):
        """Invoke a function on the wallpaper root; returns its JSON-able result."""
        assert self.qml is not None
        ts = int(time.time() * 1000)
        self.call_file.write_text(
            json.dumps({"ts": ts, "fn": fn, "args": list(args), "withCallback": with_callback}), encoding="utf-8",
        )
        marker = f"HARNESS-CALL {ts} "
        self.assertTrue(
            self.wait_for(lambda: self.qml.has(marker) or self.qml.has(f"HARNESS-CALL-ERROR {ts}"), timeout),
            f"wallpaper never ran {fn}()",
        )
        errors = [line for line in self.qml.lines if f"HARNESS-CALL-ERROR {ts}" in line]
        self.assertFalse(errors, f"{fn}() threw: {errors}")
        line = next(line for line in self.qml.lines if marker in line)
        return json.loads(line[line.index(marker) + len(marker):])

    def send(self, cmd: str, query: str = "") -> None:
        if query:
            self.iface.CommandWithQuery(cmd, query, NAMESPACE)
        else:
            self.iface.CommandInGroup(cmd, NAMESPACE)

    def assert_no_qml_errors(self) -> None:
        assert self.qml is not None
        errors = self.qml.errors()
        self.assertFalse(errors, "QML reported errors:\n" + "\n".join(errors[:40]))


class WallpaperRuntimeTests(RuntimeBase):
    wallet_key = API_KEY
    config_overrides = {
        # Cache-only slideshow: exercises the engine without the network.
        "OfflineOnlyMode": True,
        "DiskCacheEnabled": True,
        "CacheNamespace": NAMESPACE,
        "SyncAdvanceGroup": NAMESPACE,
        "SyncAdvanceEnabled": True,
        "SyncProfilesEnabled": True,
        "ConfigSchemaVersion": 3,
        "SetupWizardCompleted": True,
        "DebugLogEnabled": True,
        "SyncLockScreen": True,
        "UseKWalletForApiKey": True,
        "ShowAttribution": False,
        "SmartOfflineEnabled": False,
        "LocalSortings": "date_added",
        "CrossfadeMs": 0,
        "RandomInterval": 0,
        "PauseWhenInactive": True,
        "NotifyOnError": False,
        "NotifyOnRefresh": False,
        "AchievementsEnabled": False,
        # A plain-text copy of the wallet key, as builds before 3.7 left behind.
        "ApiKey": API_KEY,
        "DiskCacheIndexJson": json.dumps(
            {"ids": CACHE_IDS, "next": 0, "categories": {}, "purities": {}, "dimensions": {}},
        ),
    }

    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.seed_cache()
        cls.prepare_stubs()
        cls.start_wallpaper()

    def test_01_loads_and_shows_a_cached_wallpaper(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        self.assertTrue(
            self.wait_for(lambda: self.qml.state().get("visible") is True, 15),
            f"no wallpaper on screen: {self.qml.state()}\n" + self.qml.tail(),
        )
        state = self.qml.state()
        self.assertIn(state["currentWallpaperId"], CACHE_IDS)
        self.assertTrue(state["currentUrl"].startswith("file://"), state)
        self.assertTrue(self.wait_for(lambda: self.status().get("id") in CACHE_IDS))
        self.assertEqual(self.status()["cacheNamespace"], NAMESPACE)
        self.assert_no_qml_errors()

    def test_02_uses_bus_signals_not_polling(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("busSignalsActive") is True))
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("dbusServiceAvailable") is True))
        # No D-Bus read of the control file may happen while idle: the fallback
        # poll is 30 s with signals, where it used to be every 400 ms.
        log = self.cache / "wallhaven-debug.log"
        self.pump(1.0)
        started = time.time()
        self.send("pause")
        self.assertTrue(self.wait_for(lambda: self.status().get("paused") is True, 5), "pause never applied")
        self.assertLess(time.time() - started, 2.0, "pause took as long as a fallback poll would")
        self.send("resume")
        self.assertTrue(self.wait_for(lambda: self.status().get("paused") is False, 5))
        self.assertTrue(log.exists())
        self.assert_no_qml_errors()

    def test_03_external_control_file_write_is_seen(self) -> None:
        # wallhaven-ctl.sh falls back to writing the file when qdbus6 is missing.
        payload = {"cmd": "pause", "ts": int(time.time() * 1000), "group": NAMESPACE}
        (self.cache / "wallhaven-control.json").write_text(json.dumps(payload), encoding="utf-8")
        self.assertTrue(self.wait_for(lambda: self.status().get("paused") is True, 5))
        self.send("resume")
        self.assertTrue(self.wait_for(lambda: self.status().get("paused") is False, 5))

    def test_04_next_and_prev_walk_the_cache(self) -> None:
        first = self.status()["id"]
        self.send("next")
        self.assertTrue(self.wait_for(lambda: self.status().get("id") not in ("", first), 8), self.status().get("id"))
        second = self.status()["id"]
        self.assertIn(second, CACHE_IDS)
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("visible") is True, 8))
        self.send("prev")
        self.assertTrue(self.wait_for(lambda: self.status().get("id") == first, 8))
        self.assert_no_qml_errors()

    def test_05_a_stale_or_foreign_command_is_ignored(self) -> None:
        before = self.status()["id"]
        stale = {"cmd": "next", "ts": int(time.time() * 1000) - 600000, "group": NAMESPACE}
        (self.cache / "wallhaven-control.json").write_text(json.dumps(stale), encoding="utf-8")
        self.pump(1.5)
        self.assertEqual(self.status()["id"], before, "a 10-minute-old next must not run")
        self.iface.CommandWithQuery("search", "should-not-apply", "some-other-screen")
        self.pump(1.5)
        self.assertNotEqual(self.qml.state().get("searchText"), "should-not-apply")

    def test_06_sync_advance_from_a_peer_monitor(self) -> None:
        before = self.status()["id"]
        tick = json.dumps({"advanceAt": int(time.time() * 1000), "issuer": "peer-monitor"})
        self.iface.WriteTextFile(str(self.cache / f"wallhaven-sync-{NAMESPACE}.json"), tick)
        self.assertTrue(self.wait_for(lambda: self.status().get("id") not in ("", before), 8), "peer tick not followed")
        followed = self.status()["id"]
        # The follower must not rebroadcast, and replaying the tick is a no-op.
        self.pump(2.0)
        self.assertEqual(self.status()["id"], followed, "sync tick echoed into another advance")
        self.assertEqual(
            json.loads((self.cache / f"wallhaven-sync-{NAMESPACE}.json").read_text())["issuer"], "peer-monitor",
        )

    def test_07_wallet_key_stays_in_memory(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("walletStatus") == "loaded", 10), self.qml.state())
        state = self.qml.state()
        self.assertEqual(state["effectiveApiKey"], API_KEY)
        self.assertEqual(state["configApiKey"], "", "plain-text config copy of the wallet key must be scrubbed")
        self.assertTrue(self.wait_for(lambda: (self.status().get("apiHealth") or {}).get("apiKeyPresent") is True))
        self.assertEqual(self.status()["apiHealth"]["apiKeyLastFour"], API_KEY[-4:])
        # The key is in the wallet (fake) and nowhere on disk under HOME.
        for path in self.home.rglob("*"):
            if path.is_file():
                self.assertNotIn(API_KEY.encode(), path.read_bytes(), f"key leaked to {path}")
        self.assertNotIn(API_KEY, self.bin_log.read_text(encoding="utf-8"), "key leaked into a process argv")
        self.assertFalse((self.cache / "kwallet-apikey.txt").exists())

    def test_08_saving_a_typed_key_moves_it_to_the_wallet(self) -> None:
        new_key = "NewKeyTypedInSettings987654321xyz"
        self.call("saveApiKeyToKWallet", new_key, with_callback=True)
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("effectiveApiKey") == new_key, 8))
        self.assertEqual((self.state_dir / "wallet-apikey").read_text(), new_key)
        self.assertEqual(self.qml.state()["configApiKey"], "")
        self.assertTrue(self.qml.state()["useKWallet"])
        # Sync profiles are stored in the config and must not carry the key.
        self.call("saveSyncProfileForCurrentGroup")
        self.assertTrue(self.wait_for(lambda: NAMESPACE in (self.qml.state().get("syncProfiles") or "")))
        self.assertNotIn(new_key, self.qml.state()["syncProfiles"])
        self.assert_no_qml_errors()

    def test_09_lock_screen_follows_the_wallpaper(self) -> None:
        image_file = self.state_dir / "kconfig/kscreenlockerrc/Greeter/Wallpaper/org.kde.image/General/Image"
        self.send("next")
        self.assertTrue(self.wait_for(lambda: self.status().get("lockScreenSyncOk") is True, 10), self.status())
        wallpaper_id = self.status()["id"]
        self.assertTrue(
            self.wait_for(lambda: image_file.read_text().endswith(f"wallhaven-lockscreen-{wallpaper_id}.jpg"), 10),
            image_file.read_text() if image_file.exists() else "greeter Image never written",
        )
        self.assertTrue((self.cache / "wallhaven-lockscreen-current.jpg").stat().st_size > 0)
        self.assertNotIn("bash", self.bin_log.read_text(encoding="utf-8"))

    def test_10_unlock_triggers_wake_recovery(self) -> None:
        log = self.cache / "wallhaven-debug.log"
        # Let startup publishes settle so the assertions below see this change.
        self.pump(float(os.environ.get("WALLHAVEN_TEST_SETTLE", "0")))
        for saver in (self.screensaver, self.screensaver_legacy):
            saver.active = True
            saver.ActiveChanged(True)
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("screenLocked") is True, 5), "lock signal not seen")
        self.assertTrue(
            self.wait_for(lambda: self.status().get("paused") is True, 5),
            f"PauseWhenInactive ignored: {self.qml.state()}\n{self.qml.tail()}\n"
            + "\n".join(log.read_text(encoding="utf-8").splitlines()[-15:]),
        )
        before = log.read_text(encoding="utf-8").count("recoverAfterWake: unlock")
        for saver in (self.screensaver, self.screensaver_legacy):
            saver.active = False
            saver.ActiveChanged(False)
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("screenLocked") is False, 5))
        self.assertTrue(
            self.wait_for(lambda: log.read_text(encoding="utf-8").count("recoverAfterWake: unlock") > before, 5),
            "unlock did not run wake recovery",
        )
        self.pump(0.5)
        # Both object paths signalled; recovery must have run exactly once.
        self.assertEqual(log.read_text(encoding="utf-8").count("recoverAfterWake: unlock"), before + 1)
        self.assertTrue(self.wait_for(lambda: self.status().get("paused") is False, 5), "did not resume after unlock")
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("visible") is True, 10), "blank after unlock")

    def cached_shows(self) -> int:
        log = self.cache / "wallhaven-debug.log"
        return log.read_text(encoding="utf-8").count("Offline mode — showing cached wallpaper.")

    def test_10a_applied_settings_refetch_once(self) -> None:
        # Regression: per-key handlers (onSearchTextChanged, …) never fire for
        # KConfig's capitalized keys, so settings applied in the dialog used to
        # change nothing until the next manual reload.
        self.pump(1.0)
        before = self.cached_shows()
        self.call("__config", {"SearchText": "applied-in-dialog", "Sortings": "toplist", "PuritySketchy": False})
        self.assertTrue(self.wait_for(lambda: self.cached_shows() > before, 5), "applied settings did not refetch")
        self.pump(1.5)
        self.assertEqual(self.cached_shows(), before + 1, "three changed keys must coalesce into one refetch")
        # A setting that does not affect the search must not refetch at all.
        self.call("__config", {"CrossfadeMs": 0, "ShowStatusBanner": True, "AttributionCorner": "top-left"})
        self.pump(1.5)
        self.assertEqual(self.cached_shows(), before + 1)
        self.assert_no_qml_errors()

    def test_10b_liking_a_wallpaper_keeps_it_on_screen(self) -> None:
        self.pump(0.5)
        before = self.cached_shows()
        shown = self.qml.state()["currentWallpaperId"]
        self.call("__set", "_currentTags", "nebula, stars")
        self.call("rateCurrentWallpaper", True)
        self.assertTrue(self.wait_for(lambda: "nebula" in (self.qml.state().get("tagFavorites") or ""), 5))
        self.pump(1.5)
        self.assertEqual(self.cached_shows(), before, "liking must not trigger a refetch")
        self.assertEqual(self.qml.state()["currentWallpaperId"], shown)

    def test_10c_interval_change_applies_immediately(self) -> None:
        self.assertFalse(self.status().get("slideshowActive"))
        self.call("__config", {"RandomInterval": 5})
        self.assertTrue(
            self.wait_for(lambda: self.status().get("slideshowActive") is True
                          and 0 < self.status().get("nextChangeMs", 0) <= 5 * 60 * 1000, 5),
            f"interval change not applied: {self.status().get('nextChangeMs')}",
        )
        self.call("__config", {"RandomInterval": 0})
        self.assertTrue(self.wait_for(lambda: self.status().get("slideshowActive") is False, 5))

    def test_10d_offline_mode_uses_cached_tags(self) -> None:
        # Cache-only modes must not look tags up online; the ones stored with
        # the cached file are used instead.
        for wallpaper_id in CACHE_IDS:
            self.call("setCacheEntryTags", wallpaper_id, f"tags-of-{wallpaper_id}")
        self.send("next")
        self.assertTrue(
            self.wait_for(lambda: self.status().get("tags") == f"tags-of-{self.status().get('id')}", 8),
            f"id={self.status().get('id')} tags={self.status().get('tags')!r}",
        )

    def test_11_every_control_command_runs_without_errors(self) -> None:
        # Commands that would open a browser or hit the network are left out
        # (open, like/dislike, testkey, importpreset, warm, trip).
        for cmd, query in (
            ("pin", ""), ("unpin", ""), ("copyid", ""), ("copyurl", ""), ("copytags", ""), ("info", ""),
            ("prune", ""), ("cancelwarm", ""), ("savesearch", "runtime-test"), ("applysearch", "runtime-test"),
            ("purity", "110"), ("undo", ""), ("history", CACHE_IDS[0]), ("outageoffline", ""),
            ("resumeonline", ""), ("endtrip", ""), ("copysearch", "nebula"), ("search", "mountains"),
            ("reload", ""), ("pause", ""), ("resume", ""), ("block", ""), ("clearkey", ""),
        ):
            self.send(cmd, query)
            self.pump(0.35)
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("searchText") == "mountains", 5))
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("effectiveApiKey") == "", 5), "clearkey ignored")
        self.assert_no_qml_errors()

    def test_12_settings_dialog_entry_points(self) -> None:
        entries = self.call("getCacheEntries")
        self.assertTrue(entries, "cache entries visible to the settings dialog")
        self.call("pinCacheId", CACHE_IDS[1])
        self.assertTrue(any(e.get("pinned") for e in self.call("getCacheEntries")))
        self.call("unpinCacheId", CACHE_IDS[1])
        self.call("setCacheEntryTags", CACHE_IDS[1], "sky, clouds")
        self.call("refreshMonitorTrustMap")
        self.call("copyDebugInfo")
        self.call("showDebugLogTail")
        self.call("applyLaptopMode")
        self.call("applyDesktopMode")
        self.call("clearSeenHistory")
        self.call("clearWallpaperHistory")
        self.call("exportSettingsToFile", str(self.home / "export.json"))
        self.assertTrue(self.wait_for(lambda: (self.home / "export.json").exists(), 5), "settings export not written")
        self.assertNotIn(API_KEY, (self.home / "export.json").read_text())
        self.call("evictCacheId", CACHE_IDS[3])
        self.assertTrue(self.wait_for(
            lambda: not (self.cache / f"wallhaven-cache-{NAMESPACE}-03.jpg").exists(), 5), "evicted file not removed")
        self.call("clearDiskCache")
        self.assertTrue(self.wait_for(lambda: not list(self.cache.glob("wallhaven-cache-*.jpg")), 8))
        self.pump(0.5)
        self.assert_no_qml_errors()

    def test_13_log_is_clean_at_the_end(self) -> None:
        self.pump(1.0)
        self.assert_no_qml_errors()
        self.assertIsNone(self.qml.proc.poll(), "qml runtime exited unexpectedly")


class PollingFallbackTests(RuntimeBase):
    """Plasma without SignalWatcher: BusSignals.qml fails to load, polling takes over."""

    config_overrides = dict(WallpaperRuntimeTests.config_overrides, ApiKey="", UseKWalletForApiKey=False)

    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.seed_cache()
        cls.prepare_stubs()
        ui = cls.tmp / "contents" / "ui"
        shutil.copytree(ROOT / "contents", cls.tmp / "contents")
        (ui / "BusSignals.qml").write_text(
            "import QtQuick\nimport BusSignals.unavailable.on.purpose\nItem {}\n", encoding="utf-8",
        )
        cls.start_wallpaper(ui)

    def test_wallpaper_still_obeys_commands(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("visible") is True, 15), self.qml.state())
        self.assertIs(self.qml.state()["busSignalsActive"], False)
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("dbusServiceAvailable") is True, 10))
        self.send("pause")
        self.assertTrue(self.wait_for(lambda: self.status().get("paused") is True, 5), "poll fallback missed pause")
        self.send("resume")
        self.assertTrue(self.wait_for(lambda: self.status().get("paused") is False, 5))
        errors = [e for e in self.qml.errors() if "BusSignals" not in e and "unavailable.on.purpose" not in e]
        self.assertFalse(errors, "\n".join(errors[:40]))


class NoHelperTests(RuntimeBase):
    """KDE Store install: only the wallpaper package, no D-Bus helper on the bus."""

    start_service = False
    config_overrides = dict(WallpaperRuntimeTests.config_overrides, ApiKey="", UseKWalletForApiKey=False)

    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.seed_cache()
        cls.prepare_stubs()
        cls.start_wallpaper()

    def test_cached_wallpaper_shows_after_restart(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        self.assertTrue(
            self.wait_for(lambda: self.qml.state().get("visible") is True, 15),
            f"no wallpaper on screen: {self.qml.state()}\n" + self.qml.tail(60),
        )
        self.pump(6)
        self.assertIs(self.qml.state().get("visible"), True, self.qml.tail(60))
        self.assertIs(self.qml.state().get("dbusServiceAvailable"), False)


class FakeWallhaven(threading.Thread):
    """wallhaven.cc on localhost: one search result and its image.

    With `per_query`, a search for "foo" returns foo00..foo05 instead.
    """

    per_query = False
    detail_delay = 0.0  # seconds before /api/v1/w/<id> answers

    WALLPAPER_ID = "zz9fake"

    def __init__(self) -> None:
        super().__init__(daemon=True)
        import http.server

        image = png_bytes(320, 180, (30, 140, 200))
        owner = self

        class Handler(http.server.BaseHTTPRequestHandler):
            def log_message(self, *args) -> None:
                pass

            def do_HEAD(self) -> None:
                self.send_response(200)
                self.end_headers()

            def do_GET(self) -> None:
                if self.path.startswith("/api/v1/search") and owner.per_query:
                    from urllib.parse import parse_qs, urlparse
                    query = parse_qs(urlparse(self.path).query).get("q", [""])[0]
                    owner.queries.append(query)
                    body = json.dumps({
                        "data": [owner.record(f"{query}{n:02d}") for n in range(6)]
                        if not query.startswith("empty") else [],
                        "meta": {"current_page": 1, "last_page": 1, "per_page": 24, "total": 6},
                    }).encode()
                    ctype = "application/json"
                elif self.path.startswith("/api/v1/w/"):
                    owner.detail_requests += 1
                    time.sleep(owner.detail_delay)
                    body = json.dumps({"data": owner.record(self.path.split("/")[4].split("?")[0])}).encode()
                    ctype = "application/json"
                elif self.path.startswith("/api/v1/search"):
                    wid = owner.WALLPAPER_ID
                    img = f"{owner.base}/full/{wid}.png"
                    body = json.dumps({"data": [{
                        "id": wid, "url": f"{owner.base}/w/{wid}", "path": img,
                        "dimension_x": 320, "dimension_y": 180, "resolution": "320x180", "ratio": "1.78",
                        "category": "general", "purity": "sfw", "colors": ["#1e8cc8"], "file_type": "image/png",
                        "thumbs": {"large": img, "original": img, "small": img},
                    }], "meta": {"current_page": 1, "last_page": 1, "per_page": 24, "total": 1}}).encode()
                    ctype = "application/json"
                elif self.path.startswith("/full/") or self.path.startswith("/lg/"):
                    body, ctype = image, "image/png"
                else:
                    body, ctype = b"{}", "application/json"
                self.send_response(200)
                self.send_header("Content-Type", ctype)
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

        self.server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        self.base = f"http://127.0.0.1:{self.server.server_address[1]}"

        self.queries: list[str] = []
        self.detail_requests = 0

    def record(self, wid: str) -> dict:
        img = f"{self.base}/full/{wid}.png"
        return {
            "id": wid, "url": f"{self.base}/w/{wid}", "path": img, "dimension_x": 320, "dimension_y": 180,
            "resolution": "320x180", "ratio": "1.78", "category": "general", "purity": "sfw",
            "colors": ["#1e8cc8"], "file_type": "image/png", "tags": [],
            "thumbs": {"large": img, "original": img, "small": img},
        }

    def run(self) -> None:
        self.server.serve_forever()

    def stop(self) -> None:
        self.server.shutdown()
        self.server.server_close()


class NoHelperOnlineRestartTests(RuntimeBase):
    """KDE Store install, first login online, then a reboot: the wallpaper must come back.

    No D-Bus helper and no pre-seeded cache; wallhaven.cc is a local fake server.
    """

    start_service = False
    config_overrides = dict(
        WallpaperRuntimeTests.config_overrides,
        ApiKey="", UseKWalletForApiKey=False, OfflineOnlyMode=False, DiskCacheIndexJson="",
        SyncLockScreen=False, RandomInterval=0,
    )

    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.fake = FakeWallhaven()
        cls.fake.start()
        for key in ("http_proxy", "https_proxy", "HTTP_PROXY", "HTTPS_PROXY"):
            cls.env.pop(key, None)
        cls.prepare_stubs()
        shutil.copytree(ROOT / "contents", cls.tmp / "contents")
        for path in list((cls.tmp / "contents").rglob("*.qml")) + list((cls.tmp / "contents").rglob("*.js")):
            text = path.read_text(encoding="utf-8")
            patched = (text.replace("https://th.wallhaven.cc", cls.fake.base)
                       .replace("https://w.wallhaven.cc", cls.fake.base)
                       .replace("https://wallhaven.cc", cls.fake.base))
            if patched != text:
                path.write_text(patched, encoding="utf-8")
        cls.start_wallpaper(cls.tmp / "contents" / "ui")

    @classmethod
    def tearDownClass(cls) -> None:
        cls.fake.stop()
        super().tearDownClass()

    def test_wallpaper_survives_a_restart(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        wid = FakeWallhaven.WALLPAPER_ID
        self.assertTrue(
            self.wait_for(lambda: self.qml.state().get("visible") is True
                          and self.qml.state().get("currentWallpaperId") == wid, 25),
            f"first login never showed the online wallpaper: {self.qml.state()}\n" + self.qml.tail(60),
        )
        # Give the disk-cache save and the debounced config write time to run.
        self.pump(5)
        keys = ["DiskCacheIndexJson", "PreviewWallpaperId", "CacheNamespace", "CacheFileNamespace", "PreviewImage"]
        saved = self.call("__get", *keys)
        cached = sorted(p.name for p in self.cache.glob("wallhaven-cache-*"))
        self.assertTrue(cached, "nothing written to the disk cache\n" + self.qml.tail(60))
        self.assertIn(wid, saved["DiskCacheIndexJson"] or "", "cache index not saved to config")

        # "Reboot": a new plasmashell with the saved settings and wallhaven.cc unreachable.
        self.qml.stop()
        self.fake.stop()
        config = json.loads(self.config_file.read_text(encoding="utf-8"))
        config.update(saved)
        self.config_file.write_text(json.dumps(config), encoding="utf-8")
        type(self).qml = None
        self.start_wallpaper(self.tmp / "contents" / "ui")
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        self.assertTrue(
            self.wait_for(lambda: self.qml.state().get("visible") is True, 15),
            f"blank desktop after restart: {self.qml.state()}\n" + self.qml.tail(60),
        )
        self.assertEqual(self.qml.state()["currentWallpaperId"], wid)
        self.assertTrue(self.qml.state()["currentUrl"].startswith("file://"), self.qml.state())


class OnlineFeatureTests(RuntimeBase):
    """Weighted searches, learning from likes and showing a picked wallpaper."""

    config_overrides = dict(
        WallpaperRuntimeTests.config_overrides,
        ApiKey="", UseKWalletForApiKey=False, OfflineOnlyMode=False, DiskCacheIndexJson="",
        SyncLockScreen=False, SyncAdvanceEnabled=False, SearchText="unused", DedupEnabled=False,
        WeightedSearchesEnabled=True, WeightedSearches="50|alpha\n50|bravo\n20|empty",
    )

    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.fake = FakeWallhaven()
        cls.fake.per_query = True
        cls.fake.start()
        for key in ("http_proxy", "https_proxy", "HTTP_PROXY", "HTTPS_PROXY"):
            cls.env.pop(key, None)
        cls.prepare_stubs()
        shutil.copytree(ROOT / "contents", cls.tmp / "contents")
        for path in list((cls.tmp / "contents").rglob("*.qml")) + list((cls.tmp / "contents").rglob("*.js")):
            text = path.read_text(encoding="utf-8")
            path.write_text(text.replace("https://th.wallhaven.cc", cls.fake.base)
                            .replace("https://w.wallhaven.cc", cls.fake.base)
                            .replace("https://wallhaven.cc", cls.fake.base), encoding="utf-8")
        cls.start_wallpaper(cls.tmp / "contents" / "ui")

    @classmethod
    def tearDownClass(cls) -> None:
        cls.fake.stop()
        super().tearDownClass()

    def current(self) -> str:
        return str(self.qml.state().get("currentWallpaperId") or "")

    def test_1_searches_are_mixed_per_wallpaper(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        self.assertTrue(self.wait_for(lambda: self.current()[:5] in ("alpha", "bravo"), 20), self.qml.tail(40))
        shown = [self.current()[:5]]
        for _ in range(24):
            self.send("next")
            self.pump(0.5)
            shown.append(self.current()[:5])
        self.assertEqual(set(shown), {"alpha", "bravo"}, shown)
        switches = sum(a != b for a, b in zip(shown, shown[1:]))
        self.assertGreater(switches, 3, f"not mixed per wallpaper: {shown}")
        self.assertNotIn("unused", self.fake.queries)
        self.assert_no_qml_errors()

    def test_2_show_displays_the_picked_wallpaper(self) -> None:
        before = self.call("__get", "SearchText", "WeightedSearchesEnabled")
        self.send("show", "pick42")
        self.assertTrue(self.wait_for(lambda: self.current() == "pick42", 10), self.qml.tail(30))
        self.assertEqual(self.call("__get", "SearchText", "WeightedSearchesEnabled"), before)
        self.send("show", "../../etc")
        self.pump(1)
        self.assertEqual(self.current(), "pick42", "an invalid id must be ignored")

    def test_3_likes_are_learned_without_touching_the_search(self) -> None:
        self.call("__config", {"LearnFromLikes": True})
        self.send("like")
        self.assertTrue(self.wait_for(
            lambda: "category:general" in self.call("__get", "TasteProfileJson")["TasteProfileJson"], 10))
        saved = self.call("__get", "TagFavoritesJson", "TasteProfileJson")
        self.assertIn("color:#1e8cc8", saved["TasteProfileJson"])
        self.assertIn(saved["TagFavoritesJson"] or "[]", ("[]", ""))
        self.assertEqual(self.current(), "pick42", "a like must keep the wallpaper")
        self.call("resetTasteProfile")
        self.assertEqual(self.call("__get", "TasteProfileJson")["TasteProfileJson"], "{}")

    def test_4_an_explicit_search_wins(self) -> None:
        self.send("search", "charlie")
        self.assertTrue(self.wait_for(lambda: self.current().startswith("charlie"), 10), self.qml.tail(30))
        self.assert_no_qml_errors()


class ExplicitSearchTests(OnlineFeatureTests):
    """A search the user starts is used, whatever the search type was."""

    for _name in [n for n in dir(OnlineFeatureTests) if n.startswith("test_")]:
        locals()[_name] = None

    SWITCHES = ("TimeOfDayEnabled", "ScheduleEnabled", "WeightedSearchesEnabled")
    WORDS = {"DaySearch": "oldday", "NightSearch": "oldday", "WeekdaySearch": "oldweek",
             "WeekendSearch": "oldweek", "WeightedSearches": "1|oldmix"}

    def use(self, *on: str) -> None:
        self.call("__config", {**self.WORDS, **{key: key in on for key in self.SWITCHES}})
        self.assertTrue(self.wait_for(lambda: self.current().startswith("old"), 15), self.qml.tail(20))
        self.pump(0.5)

    def switches(self) -> list:
        saved = self.call("__get", *self.SWITCHES)
        return [key for key in self.SWITCHES if saved[key]]

    def assert_search_used(self, word: str) -> None:
        self.assertTrue(
            self.wait_for(lambda: self.current().startswith(word), 10),
            f"shows {self.current()}; searches: {self.fake.queries[-4:]}")
        self.assertEqual(self.switches(), [])
        saved = self.call("__get", *self.WORDS)
        self.assertEqual(saved, self.WORDS, "the other searches are kept for later")

    def test_1_panel_search_and_undo(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        for number, switch in enumerate(self.SWITCHES):
            with self.subTest(switch=switch):
                self.use(switch)
                self.send("search", f"fresh{number}")
                self.assert_search_used(f"fresh{number}")
                self.send("undo")
                self.assertTrue(self.wait_for(lambda: self.switches() == [switch], 5), self.switches())
                self.assertTrue(self.wait_for(lambda: self.current().startswith("old"), 10), self.current())

    def test_2_saved_search(self) -> None:
        self.call("__config", {"SavedSearchesJson": json.dumps([{"name": "mine", "query": "saved"}])})
        self.use("ScheduleEnabled")
        self.send("applysearch", "mine")
        self.assert_search_used("saved")

    def test_3_similar(self) -> None:
        self.use("TimeOfDayEnabled")
        shown = self.current()
        self.send("similar")
        self.assert_search_used(f"like:{shown}")
        self.send("undo")
        self.assertTrue(self.wait_for(lambda: self.switches() == ["TimeOfDayEnabled"], 5), self.switches())

    def test_4_imported_preset(self) -> None:
        self.use("TimeOfDayEnabled", "ScheduleEnabled")
        self.call("applyImportedPresetPayload", json.dumps({"name": "p", "SearchText": "preset"}))
        self.assert_search_used("preset")
        self.send("undo")
        self.assertTrue(
            self.wait_for(lambda: self.switches() == ["TimeOfDayEnabled", "ScheduleEnabled"], 5), self.switches())

    def test_5_automatic_changes_keep_the_schedule(self) -> None:
        self.use("ScheduleEnabled")
        self.call("__config", {
            "TimeCapsulesJson": json.dumps([{"date": time.strftime("%m-%d"), "query": "capsule", "label": ""}]),
            "TimeCapsuleLastAppliedDate": ""})
        self.call("checkTimeCapsules")
        self.pump(1)
        self.assertTrue(self.wait_for(lambda: self.current().startswith("capsule"), 10), "the capsule did run")
        self.assertEqual(self.switches(), ["ScheduleEnabled"])
        self.call("__config", {"TimeCapsulesJson": "[]"})

    def test_5b_variety_watch_keeps_the_search_type_and_undo(self) -> None:
        for switch in self.SWITCHES:
            with self.subTest(switch=switch):
                self.use(switch)
                undo = self.call("__get", "SettingsUndoJson")
                self.send("autosearch", "variety")
                self.assertTrue(self.wait_for(
                    lambda: self.call("__get", "SearchText")["SearchText"] == "variety", 5))
                self.assertEqual(self.switches(), [switch])
                self.assertEqual(self.call("__get", "SettingsUndoJson"), undo)
                self.call("__config", {"SearchText": "unused"})
        self.call("__config", {key: False for key in self.SWITCHES})
        self.send("autosearch", "variety")
        self.assertTrue(self.wait_for(lambda: self.current().startswith("variety"), 10), self.current())

    def test_6_log_is_clean(self) -> None:
        self.assert_no_qml_errors()


class CancelledRequestTests(OnlineFeatureTests):
    """Moving on cancels running requests; that is not a lost connection.

    It used to count as one, so the next connectivity check (up to 45 s later)
    "reconnected" and changed the wallpaper again.
    """

    config_overrides = dict(
        OnlineFeatureTests.config_overrides, ShowAttribution=True, WeightedSearchesEnabled=False, SearchText="alpha")

    for _name in [n for n in dir(OnlineFeatureTests) if n.startswith("test_")]:
        locals()[_name] = None

    def test_next_while_details_load_is_not_an_outage(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        self.assertTrue(self.wait_for(lambda: self.current().startswith("alpha"), 15), self.qml.tail(30))
        self.pump(1)
        self.fake.detail_delay = 3
        asked = self.fake.detail_requests
        for _ in range(4):
            self.send("next")
            self.pump(0.4)
        self.assertGreater(self.fake.detail_requests, asked + 1, "the test needs requests to cancel")
        self.pump(0.6)
        state = self.qml.state()
        self.assertIs(state["needsReconnect"], False, "cancelling looked like a lost connection")
        self.assertIs(state["connectivityOnline"], True)
        self.assertIs(state["apiHealthy"], True)
        # What the 45 s timer does: it must not change the wallpaper.
        before = self.current()
        self.fake.detail_delay = 0
        self.call("checkConnectivity")
        self.pump(2)
        self.assertEqual(self.current(), before)

    def test_zz_a_real_failure_still_counts(self) -> None:
        self.fake.stop()
        self.send("search", "bravo")
        self.assertTrue(self.wait_for(lambda: self.qml.state()["needsReconnect"] is True, 15), self.qml.state())


class TimeCapsuleTests(OnlineFeatureTests):
    """A capsule decides on its day only and never changes the settings."""

    SAVED = {
        "SearchText": "usual", "BrowseMode": "search", "WallpaperOfDayEnabled": True,
        "TimeOfDayEnabled": False, "ScheduleEnabled": True, "WeightedSearchesEnabled": False,
        "WeekdaySearch": "usual", "WeekendSearch": "usual", "WeightedSearches": "1|usual",
    }
    config_overrides = dict(OnlineFeatureTests.config_overrides, **SAVED)
    TOMORROW_MS = staticmethod(lambda: int((time.time() + 86400) * 1000))

    for _name in [n for n in dir(OnlineFeatureTests) if n.startswith("test_")]:
        locals()[_name] = None

    def setUp(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        # Without a capsule the saved settings decide.
        self.call("__config", {"TimeCapsulesJson": "[]"})
        self.call("__config", {**self.SAVED, "TimeCapsuleEndedKey": "", "SettingsUndoJson": ""})
        self.assert_shows("usual")
        self.pump(0.6)

    def assert_shows(self, word: str) -> None:
        self.assertTrue(self.wait_for(lambda: self.current().startswith(word), 12),
                        f"shows {self.current()}, wanted {word}; searches {self.fake.queries[-4:]}")

    def start(self, query: str = "capsule", **settings) -> None:
        if settings:
            self.call("__config", settings)
            self.pump(1)
        self.call("__config", {"TimeCapsulesJson": json.dumps(
            [{"date": time.strftime("%m-%d"), "query": query, "label": "Party"}])})
        self.assert_shows(query)
        self.pump(0.6)

    def saved(self) -> dict:
        return self.call("__get", *self.SAVED)

    def test_a_day_with_every_search_type(self) -> None:
        for on in ("TimeOfDayEnabled", "ScheduleEnabled", "WeightedSearchesEnabled", None):
            with self.subTest(search_type=on):
                switches = {k: k == on for k in ("TimeOfDayEnabled", "ScheduleEnabled", "WeightedSearchesEnabled")}
                self.start(DaySearch="usual", NightSearch="usual", **switches)
                before = self.saved()
                self.send("next")
                self.pump(1)
                self.assert_shows("capsule")
                self.assertEqual(self.saved(), {**self.SAVED, **switches})
                # Midnight.
                self.call("checkTimeCapsules", self.TOMORROW_MS())
                self.assert_shows("usual")
                self.assertEqual(self.saved(), before, "nothing had to be put back")
                self.call("__config", {"TimeCapsulesJson": "[]"})
                self.pump(0.5)

    def test_from_a_mode_without_requests(self) -> None:
        self.start(BrowseMode="playlist")
        self.assertEqual(self.saved()["BrowseMode"], "playlist")
        asked = len(self.fake.queries)
        self.call("checkTimeCapsules", self.TOMORROW_MS())
        self.send("next")
        self.pump(1.5)
        self.assertEqual(len(self.fake.queries), asked, "the playlist makes no requests again")

    def test_user_search_ends_it_and_undo_brings_it_back(self) -> None:
        self.start()
        self.send("search", "mine")
        self.assert_shows("mine")
        self.call("checkTimeCapsules")  # the next minute
        self.pump(1)
        self.assert_shows("mine")
        self.assertIn("|capsule", self.call("__get", "TimeCapsuleEndedKey")["TimeCapsuleEndedKey"],
                      "kept, so a restart does not bring it back")
        self.send("undo")
        self.assert_shows("capsule")
        self.assertEqual(self.saved(), self.SAVED)

    def test_the_same_search_again_still_ends_it(self) -> None:
        # Nothing in the settings changes here, so it cannot be noticed there.
        self.start(ScheduleEnabled=False, WallpaperOfDayEnabled=False)
        self.send("search", "usual")
        self.assert_shows("usual")

    def test_settings_dialog(self) -> None:
        self.start()
        self.call("__config", {"MinWidth": "100"})
        self.pump(1.5)
        self.assertEqual(self.qml.state()["capsule"], "capsule", "a filter keeps it")
        self.call("__config", {"WeekdaySearch": "edited", "WeekendSearch": "edited"})
        self.assert_shows("edited")
        self.call("__config", {"MinWidth": ""})

    def test_presets(self) -> None:
        self.start()
        self.call("applyImportedPresetPayload", json.dumps({"name": "f", "MinWidth": "50"}))
        self.pump(1.5)
        self.assertEqual(self.qml.state()["capsule"], "capsule", "only filters")
        self.call("applyImportedPresetPayload", json.dumps({"name": "s", "SearchText": "preset", "MinWidth": ""}))
        self.assert_shows("preset")

    def test_variety_watch_does_not_end_it(self) -> None:
        self.start(ScheduleEnabled=False)
        self.send("autosearch", "variety")
        self.assertTrue(self.wait_for(lambda: self.saved()["SearchText"] == "variety", 5))
        self.pump(1.5)
        self.assert_shows("capsule")
        self.call("checkTimeCapsules", self.TOMORROW_MS())
        self.assert_shows("variety")

    def test_removing_or_replacing_it(self) -> None:
        self.start()
        self.start("second")
        self.call("__config", {"TimeCapsulesJson": "[]"})
        self.assert_shows("usual")

    def test_zz_log_is_clean(self) -> None:
        self.assert_no_qml_errors()
        self.assertFalse([line for line in self.qml.lines if "Binding loop" in line])


class TimeCapsuleRestartTests(OnlineFeatureTests):
    """Today's capsule is used from the first fetch after a login."""

    config_overrides = dict(
        OnlineFeatureTests.config_overrides, WeightedSearchesEnabled=False, SearchText="usual",
        TimeCapsulesJson=json.dumps([{"date": time.strftime("%m-%d"), "query": "capsule", "label": ""}]),
        # Shown and announced earlier today.
        TimeCapsuleLastAppliedDate=time.strftime("%Y-%m-%d"))

    for _name in [n for n in dir(OnlineFeatureTests) if n.startswith("test_")]:
        locals()[_name] = None

    def test_first_search(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.current().startswith("capsule"), 20), self.qml.tail(30))
        self.assertEqual(set(self.fake.queries), {"capsule"}, "the usual search is not fetched first")


class EndedCapsuleRestartTests(TimeCapsuleRestartTests):
    config_overrides = dict(
        TimeCapsuleRestartTests.config_overrides, TimeCapsuleEndedKey=time.strftime("%Y-%m-%d") + "|capsule")

    def test_first_search(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.current().startswith("usual"), 20), self.qml.tail(30))
        self.assertNotIn("capsule", self.fake.queries)


class EmptyWeightedSearchTests(OnlineFeatureTests):
    """A weighted search without results must not stop the others."""

    # The empty one is picked first, and almost every time after that.
    config_overrides = dict(OnlineFeatureTests.config_overrides, WeightedSearches="9999|empty\n1|alpha")

    for _name in [n for n in dir(OnlineFeatureTests) if n.startswith("test_")]:
        locals()[_name] = None

    def test_1_first_wallpaper_and_next_use_another_search(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        self.assertTrue(
            self.wait_for(lambda: self.current().startswith("alpha"), 15),
            f"nothing shown; searches made: {self.fake.queries}",
        )
        for _ in range(3):
            before = self.current()
            self.send("next")
            self.assertTrue(
                self.wait_for(lambda: self.current() not in ("", before), 5), f"next did nothing on {before}")
            self.pump(0.5)
        self.assertTrue(self.current().startswith("alpha"))

    def test_2_all_searches_empty_gives_up(self) -> None:
        self.call("__config", {"WeightedSearches": "1|empty1\n1|empty2\n1|empty3"})
        self.pump(6)
        tried = [q for q in self.fake.queries if q in ("empty1", "empty2", "empty3")]
        self.assertEqual(sorted(tried), ["empty1", "empty2", "empty3"], "each one is asked exactly once")
        self.assertIs(self.qml.state().get("visible"), True, "the old wallpaper stays")
        self.assert_no_qml_errors()


class SpanTests(RuntimeBase):
    """Two screens (one wallpaper process each) spanning one wallpaper."""

    config_overrides = dict(
        WallpaperRuntimeTests.config_overrides,
        ApiKey="", UseKWalletForApiKey=False, SyncLockScreen=False, SyncAdvanceEnabled=False,
        SpanScreens=True, CacheFileNamespace=NAMESPACE, KenBurnsEnabled=True,
    )

    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.seed_cache()
        screens = [{"name": f"DP-{n + 1}", "x": 1280 * n, "y": 0, "width": 1280, "height": 720,
                    "logicalDpi": 96, "logicalBaseDpi": 96, "dpr": 1} for n in range(2)]
        screen_file = cls.tmp / "screens.json"
        screen_file.write_text(json.dumps({"screens": screens}), encoding="utf-8")
        cls.env["QT_QPA_PLATFORM"] = f"offscreen:configfile={screen_file}"
        shutil.copytree(ROOT / "contents", cls.tmp / "contents")
        span = cls.tmp / "contents" / "ui" / "Span.qml"
        text = span.read_text(encoding="utf-8")
        fast = text.replace("heartbeatMs: 60000", "heartbeatMs: 1000").replace("timeoutMs: 150000", "timeoutMs: 5000")
        assert fast != text
        span.write_text(fast, encoding="utf-8")
        cls.screens: list[QmlProcess] = []
        for n in range(2):
            cls.prepare_stubs()
            config = json.loads(cls.config_file.read_text(encoding="utf-8"))
            config["SyncAdvanceGroup"] = f"DP-{n + 1}"
            config_file = cls.tmp / f"config-{n}.json"
            config_file.write_text(json.dumps(config), encoding="utf-8")
            calls = cls.tmp / f"calls-{n}.json"
            calls.write_text("", encoding="utf-8")
            harness = cls.tmp / f"span-harness-{n}.qml"
            harness.write_text((WALLPAPER_HARNESS % {
                "main_url": (cls.tmp / "contents" / "ui" / "main.qml").as_uri(), "call_url": calls.as_uri(),
            }).replace("visible: true", f"visible: true\n    screen: Qt.application.screens[{n}]\n    x: {1280 * n}", 1),
                encoding="utf-8")
            cls.screens.append(QmlProcess(
                [QML_HOST_PYTHON, str(QML_HOST), str(harness), str(cls.stubs), str(config_file)], cls.env))

    @classmethod
    def tearDownClass(cls) -> None:
        for screen in cls.screens:
            screen.stop()
        super().tearDownClass()

    def test_span(self) -> None:
        left, right = self.screens

        def spanning() -> bool:
            a, b = left.state(), right.state()
            return (a.get("areaWidth") == b.get("areaWidth") == 2560 and a["currentUrl"] == b["currentUrl"]
                    and a["visible"] is True and b["visible"] is True)

        detail = lambda: f"{left.state()}\n{right.state()}\n{left.tail(15)}\n{right.tail(15)}"  # noqa: E731
        self.assertTrue(self.wait_for(spanning, 30), detail())
        self.assertIs(left.state()["spanFollowing"], False)
        self.assertIs(right.state()["spanFollowing"], True)
        # Next on either screen moves both to the same new wallpaper.
        for group in ("DP-1", "DP-2"):
            self.pump(2)
            before = left.state()["currentUrl"]
            self.iface.CommandInGroup("next", group)
            self.assertTrue(
                self.wait_for(lambda: left.state()["currentUrl"] != before and spanning(), 10),
                f"next on {group}: " + detail(),
            )
        # Without its leader, the other screen goes back to a normal wallpaper.
        left.stop()
        self.assertTrue(self.wait_for(lambda: right.state().get("areaWidth") == 1280, 20), right.state())
        self.assertIs(right.state()["spanFollowing"], False)
        self.assertFalse(left.errors() + right.errors(), "\n".join(left.errors() + right.errors()))


class CacheNamespaceChangeTests(RuntimeBase):
    """The cache file namespace is wrong at start and becomes right a moment later.

    Plasma can create the wallpaper before it is in a window, when Screen.name is
    still empty. A valid cache entry must not be dropped because of that.
    """

    start_service = False
    config_overrides = dict(
        WallpaperRuntimeTests.config_overrides,
        ApiKey="", UseKWalletForApiKey=False, CacheNamespace="early-name",
        PreviewWallpaperId=CACHE_IDS[0],
    )

    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.seed_cache()  # files are stored under NAMESPACE, not "early-name"
        cls.prepare_stubs()
        cls.start_wallpaper()

    def test_entries_survive_a_late_namespace(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        self.call("__config", {"CacheNamespace": NAMESPACE})
        self.assertTrue(
            self.wait_for(lambda: self.qml.state().get("visible") is True, 20),
            f"blank desktop: {self.qml.state()}\n" + self.qml.tail(40),
        )
        index = json.loads(self.call("__get", "DiskCacheIndexJson")["DiskCacheIndexJson"])
        self.assertEqual([i for i in index["ids"] if i], CACHE_IDS, "valid cache entries were evicted")


class PreviewFallbackTests(RuntimeBase):
    """Nothing in the cache and no network: the last preview beats a blank desktop."""

    start_service = False

    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.preview = cls.cache / "wallhaven-preview-old.png"
        cls.preview.write_bytes(png_bytes(480, 270, (90, 90, 160)))
        cls.config_overrides = dict(
            WallpaperRuntimeTests.config_overrides,
            ApiKey="", UseKWalletForApiKey=False, DiskCacheIndexJson="",
            PreviewImage=cls.preview.as_uri(), PreviewWallpaperId="gone99",
        )
        cls.prepare_stubs()
        cls.start_wallpaper()

    def test_preview_is_shown_and_not_cached(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        self.assertTrue(
            self.wait_for(lambda: self.qml.state().get("visible") is True, 15),
            f"blank desktop: {self.qml.state()}\n" + self.qml.tail(40),
        )
        self.pump(5)
        self.assertEqual(self.qml.state()["currentUrl"], self.preview.as_uri())
        self.assertFalse(list(self.cache.glob("wallhaven-cache-*")), "the preview must not enter the cache")
        self.assert_no_qml_errors()


class SettingsDialogRuntimeTests(RuntimeBase):
    """config.qml loads next to a running wallpaper and sees the wallet-held key."""

    wallet_key = API_KEY
    config_overrides = dict(WallpaperRuntimeTests.config_overrides, ApiKey="")
    language = ""

    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.seed_cache()
        cls.prepare_stubs()
        cls.catalog = {}
        if cls.language:
            cls.catalog = json.loads((ROOT / "po" / "catalog" / f"{cls.language}.json").read_text(encoding="utf-8"))
        harness = cls.tmp / "settings-harness.qml"
        cls.call_file = cls.tmp / "harness-call.json"
        cls.call_file.write_text("", encoding="utf-8")
        ui = ROOT / "contents" / "ui"
        harness.write_text(SETTINGS_HARNESS % {
            "main_url": (ui / "main.qml").as_uri(),
            "config_url": (ui / "config.qml").as_uri(),
            "call_url": cls.call_file.as_uri(),
            "catalog": json.dumps(cls.catalog),
        }, encoding="utf-8")
        cls.qml = QmlProcess(
            [QML_HOST_PYTHON, str(QML_HOST), str(harness), str(cls.stubs), str(cls.config_file)], cls.env,
        )

    def test_dialog_loads_and_uses_the_wallet_key(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 30), self.qml.tail())
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("hasLiveWallpaper") is True, 10), self.qml.state())
        # The key lives in the wallet: the field is empty, yet "Test API key",
        # collection loading and test searches still have a key to use.
        self.assertTrue(
            self.wait_for(lambda: self.qml.state().get("dialogEffectiveKey") == API_KEY, 10), self.qml.state(),
        )
        self.assertEqual(self.qml.state()["dialogApiKeyField"], "")
        # Helper availability comes from the running wallpaper, without pinging.
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("dialogPollCompleted") is True, 5))
        self.assertIs(self.qml.state()["dialogServiceOnline"], True)
        # A key typed into the field wins over the wallet copy.
        self.call("__setDialog", "cfg_ApiKey", "TypedKeyInTheDialog0123456789")
        self.assertTrue(
            self.wait_for(lambda: self.qml.state().get("dialogEffectiveKey") == "TypedKeyInTheDialog0123456789", 5),
        )
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("previewWallpaperId") in CACHE_IDS, 10))
        self.pump(1.0)
        if os.environ.get("WALLHAVEN_TEST_DUMP_LOG") == "1":
            print(self.qml.tail(200))
        self.assert_no_qml_errors()


    def test_forms_fit_the_settings_window(self) -> None:
        # A FormLayout is as wide as its widest item, and a wrapping Label counts
        # with its text on one line. Fields wider than the window make Kirigami
        # scroll the page sideways whenever one of them gets focus.
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 30), self.qml.tail())
        for mode in ("simple", "advanced"):
            self.call("__setDialog", "cfg_SettingsUiMode", mode)
            self.pump(0.5)
            result = self.call("__formWidths")
            self.assertGreaterEqual(result["forms"], 7, result)
            self.assertLess(result["widest"], 760, f"{mode}: use settings.helpTextWidth on wide items")
        loops = [line for line in self.qml.lines if "Binding loop" in line]
        self.assertFalse(loops, "\n".join(loops))

    def test_every_switch_is_wired_through_to_its_tab(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 30), self.qml.tail())
        result = self.call("__toggleAll")
        self.assertGreater(result["checked"], 40)
        self.assertEqual(result["broken"], [])


BROWSE_HARNESS = """import QtQuick
import QtQuick.Window
import "%(ui_url)s"

Window {
    id: win
    visible: true
    width: 480
    height: 420
    property string pickedId: ""

    function i18n(text) {
        var out = String(text);
        for (var i = 1; i < arguments.length; i++)
            out = out.split("%%" + i).join(String(arguments[i]));
        return out;
    }

    Item {
        id: area
        anchors.fill: parent
        BrowsePopup {
            id: popup
            apiBase: "%(api)s"
            width: area.width
            onPicked: function(id) { win.pickedId = id; }
            Component.onCompleted: search("delta")
        }
    }

    Timer {
        interval: 200
        running: true
        repeat: true
        onTriggered: {
            console.log("HARNESS-STATE " + JSON.stringify({ count: popup.count, message: popup.message, busy: popup.busy }));
        }
    }
}
"""


class BrowsePopupTests(RuntimeBase):
    """The panel's visual search, against the fake wallhaven.cc."""

    start_service = False

    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.fake = FakeWallhaven()
        cls.fake.per_query = True
        cls.fake.start()
        for key in ("http_proxy", "https_proxy", "HTTP_PROXY", "HTTPS_PROXY"):
            cls.env.pop(key, None)
        cls.prepare_stubs()
        harness = cls.tmp / "browse-harness.qml"
        harness.write_text(BROWSE_HARNESS % {
            "ui_url": (ROOT / "plasmoid" / "contents" / "ui").as_uri(),
            "api": cls.fake.base + "/api/v1/search",
        }, encoding="utf-8")
        cls.qml = QmlProcess(
            [QML_HOST_PYTHON, str(QML_HOST), str(harness), str(cls.stubs), str(cls.config_file)], cls.env)

    @classmethod
    def tearDownClass(cls) -> None:
        cls.fake.stop()
        super().tearDownClass()

    def test_results_are_listed(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("count") == 6, 15), self.qml.tail(40))
        self.assertEqual(self.qml.state()["message"], "")
        self.assertEqual(self.fake.queries, ["delta"], "exactly one request per search")
        self.pump(2)
        self.assert_no_qml_errors()


class SettingsLayoutTests(SettingsDialogRuntimeTests):
    """What All settings shows, with and without a search. Uses the real forms."""

    # Both on, which was possible before the search-type menu.
    config_overrides = dict(SettingsDialogRuntimeTests.config_overrides)

    test_dialog_loads_and_uses_the_wallet_key = None
    test_forms_fit_the_settings_window = None
    test_every_switch_is_wired_through_to_its_tab = None

    def setUp(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 30), self.qml.tail())
        self.set("SettingsUiMode", "advanced")
        self.set("BrowseMode", "search")
        for key in ("TimeOfDayEnabled", "ScheduleEnabled", "WeightedSearchesEnabled", "KenBurnsEnabled",
                    "SmartOfflineEnabled", "SmartOfflineDayAware"):
            self.set(key, False)
        self.set("DiskCacheEnabled", True)
        self.rows("")

    def set(self, key: str, value) -> None:
        self.call("__setDialog", f"cfg_{key}", value)

    def rows(self, query: str) -> dict:
        self.call("__rows", query)
        self.pump(0.3)  # bindings on `visible` and the deferred update
        return self.call("__rows")

    def test_options_hide_while_their_parent_is_off(self) -> None:
        self.assertNotIn("Ken Burns speed:", self.rows("")["tabs"][2])
        self.set("KenBurnsEnabled", True)
        self.assertIn("Ken Burns speed:", self.rows("")["tabs"][2])
        self.set("KenBurnsEnabled", False)
        # ...but a search still finds them.
        found = self.rows("ken speed")
        self.assertIn("Ken Burns speed:", found["tabs"][2])
        self.assertNotIn("Parallax:", found["tabs"][2])
        self.assertEqual(found["openTab"], 2, "opens the tab with the result")
        self.assertNotIn("Ken Burns speed:", self.rows("")["tabs"][2], "hidden again afterwards")

    def test_options_that_stay_in_use_stay_visible(self) -> None:
        self.set("DiskCacheEnabled", False)
        self.set("OfflineOnlyMode", True)
        storage = self.rows("")["tabs"][4]
        for label in ("Offline only:", "Metered network:", "Preload count:"):
            self.assertIn(label, storage)
        self.assertNotIn("Max cache slots:", storage)
        self.assertIn("Sync group:", self.rows("")["tabs"][3])
        # Day-aware offline uses the day/night words with any search type.
        self.assertNotIn("Day search:", self.rows("")["tabs"][0])
        self.set("SmartOfflineEnabled", True)
        self.set("SmartOfflineDayAware", True)
        self.assertIn("Day search:", self.rows("")["tabs"][0])

    def test_search_covers_every_row(self) -> None:
        everything = self.rows("")
        self.assertGreater(sum(everything["counts"]), 80, everything["counts"])
        for count, labels in zip(everything["counts"], everything["tabs"]):
            self.assertEqual(count, len(labels), labels)
        # Min width ignored the search before; its tab stayed full.
        found = self.rows("battery threshold")
        self.assertEqual([t for t in found["tabs"] if t], [["Battery threshold (%):"]])
        self.assertEqual([h for h in found["headings"] if h], [["Pause automatically"]], "only its heading")
        self.assertEqual(self.rows("ultrawide ratio")["tabs"][3], ["Span screens:"], "finds help text")
        self.assertIn("Ratio:", self.rows("21×9")["tabs"][1], "finds menu choices")
        self.assertIn("Purity:", self.rows("sketchy")["tabs"][1], "finds controls inside a row")
        self.assertEqual(sum(self.rows("zzqx")["counts"]), 0)

    def test_clearing_a_search_brings_everything_back(self) -> None:
        # In the closed tabs too, where Qt reports every row as not visible.
        before = self.rows("")
        for query in ("battery", "zzqx", "cache"):
            self.rows(query)
        after = self.rows("")
        self.assertEqual(after["tabs"], before["tabs"])
        self.assertEqual(after["headings"], before["headings"])
        for label, tab in (("Browse mode:", 0), ("Disk cache:", 4), ("Lock screen:", 3)):
            self.assertIn(label, after["tabs"][tab])

    def test_typed_values_are_not_searched(self) -> None:
        self.set("SearchText", "zebrafish")
        self.assertEqual(self.rows("zebrafish")["tabs"][0], [])

    def test_no_heading_without_options(self) -> None:
        self.assertIn("Sorting", self.rows("")["headings"][0])
        self.set("BrowseMode", "local")
        local = self.rows("")
        self.assertNotIn("Sorting", local["headings"][0])
        self.assertNotIn("Collection user:", local["tabs"][0])
        self.assertIn("Local folder:", local["tabs"][0])

    def test_advanced_options_are_folded_but_searchable(self) -> None:
        maintenance = self.rows("")
        self.assertNotIn("Request timeout (sec):", maintenance["tabs"][5])
        self.assertNotIn("Network", maintenance["headings"][5])
        self.assertIn("Advanced", maintenance["headings"][5])
        self.assertIn("Request timeout (sec):", self.rows("timeout")["tabs"][5])
        self.rows("")
        self.call("__setDialog", "showAdvancedOptions", True)
        shown = self.rows("")
        self.call("__setDialog", "showAdvancedOptions", False)
        for label in ("Variety folder:", "Panel tint hint:", "Request timeout (sec):", "Debug log:"):
            self.assertIn(label, shown["tabs"][5])

    def test_search_type_menu(self) -> None:
        def flags() -> list:
            return self.qml.state()["searchFlags"]

        # Conflicting old settings: shows what the engine uses and changes nothing.
        self.set("TimeOfDayEnabled", True)
        self.set("ScheduleEnabled", True)
        shown = self.rows("")["tabs"][0]
        self.assertIn("Day search:", shown)
        self.assertNotIn("Weekday search:", shown)
        self.assertNotIn("Search string:", shown)
        self.assertTrue(self.wait_for(lambda: flags() == [True, True, False], 3), flags())
        self.call("__pickSearchType", 0)  # what the menu already shows is index 1
        self.assertTrue(self.wait_for(lambda: flags() == [False, False, False], 3), flags())
        self.assertIn("Search string:", self.rows("")["tabs"][0])
        for index, expected, label in ((2, [False, True, False], "Weekend search:"),
                                       (3, [False, False, True], "Weighted searches:"),
                                       (1, [True, False, False], "Night search:")):
            self.call("__pickSearchType", index)
            self.assertTrue(self.wait_for(lambda: flags() == expected, 3), (index, flags()))
            self.assertIn(label, self.rows("")["tabs"][0])
        # The menu keeps following the settings after it was used.
        self.set("TimeOfDayEnabled", False)
        self.assertIn("Search string:", self.rows("")["tabs"][0])

    def test_applying_a_preset_updates_every_field_of_the_dialog(self) -> None:
        # Apply writes the dialog's values back; a stale one would undo the preset.
        self.set("ScheduleEnabled", True)
        self.call("__applyPreset", {"name": "p", "SearchText": "plain"})
        self.assertTrue(self.wait_for(lambda: self.qml.state()["searchFlags"] == [False, False, False], 3),
                        self.qml.state()["searchFlags"])
        self.call("__applyPreset", {
            "name": "q", "ScheduleEnabled": True, "WeekdaySearch": "work", "WeekendSearch": "rest"})
        self.assertTrue(self.wait_for(lambda: self.qml.state()["searchFlags"] == [False, True, False], 3))
        self.assertEqual(self.qml.state()["searchWords"][:2], ["work", "rest"])
        self.call("__applyPreset", {"name": "r", "WeightedSearchesEnabled": True, "WeightedSearches": "1|mix"})
        self.assertTrue(self.wait_for(lambda: self.qml.state()["searchFlags"] == [False, False, True], 3))
        self.assertEqual(self.qml.state()["searchWords"][2], "1|mix")
        saved = self.call("__currentPreset")
        self.assertEqual((saved["WeightedSearchesEnabled"], saved["WeightedSearches"]), (True, "1|mix"))
        self.call("__applyPreset", {"name": "s", "Ratio": "21x9"})
        self.pump(0.5)
        self.assertEqual(self.qml.state()["searchFlags"], [False, False, True], "filters only")

    def test_zz_log_is_clean(self) -> None:
        self.assert_no_qml_errors()
        self.assertFalse([line for line in self.qml.lines if "Binding loop" in line])


class TranslatedSettingsSearchTests(SettingsLayoutTests):
    """The search uses the words on screen, not a list of English ones."""

    language = "de"

    for _name in [n for n in dir(SettingsLayoutTests) if n.startswith("test_")]:
        locals()[_name] = None

    def test_finds_translated_names(self) -> None:
        for english, tab in (("Battery threshold (%):", 2), ("Min width:", 1), ("Request timeout (sec):", 5)):
            translated = self.catalog[english]
            self.assertNotEqual(translated, english)
            found = self.rows(translated.rstrip(":"))
            self.assertIn(translated, found["tabs"][tab], found)
            self.assertLess(sum(found["counts"]), 12, found)


class PlasmoidRuntimeTests(RuntimeBase):
    @classmethod
    def setUpClass(cls) -> None:
        super().setUpClass()
        cls.prepare_stubs()
        cls.iface.PublishMonitorStatusJson(NAMESPACE, json.dumps({
            "id": "aaa111", "paused": False, "slideshowActive": True, "nextChangeMs": 60000,
            "syncGroup": NAMESPACE, "cacheNamespace": NAMESPACE, "screenName": NAMESPACE,
            "statusUpdatedAtMs": int(time.time() * 1000),
        }))
        harness = cls.tmp / "plasmoid-harness.qml"
        harness.write_text(PLASMOID_HARNESS % {
            "main_url": (ROOT / "plasmoid" / "contents" / "ui" / "main.qml").as_uri(),
        }, encoding="utf-8")
        cls.qml = QmlProcess(
            [QML_HOST_PYTHON, str(QML_HOST), str(harness), str(cls.stubs), str(cls.config_file)], cls.env,
        )

    def test_plasmoid_loads_and_follows_status_signals(self) -> None:
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-READY"), 20), self.qml.tail())
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-FULL-READY"), 10), self.qml.tail())
        self.assertTrue(self.wait_for(lambda: self.qml.has("HARNESS-COMPACT-READY"), 10))
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("id") == "aaa111", 8), self.qml.state())
        self.assertIs(self.qml.state()["signalsActive"], True)
        self.assertIs(self.qml.state()["dbusOffline"], False)
        started = time.time()
        self.iface.PublishMonitorStatusJson(NAMESPACE, json.dumps({
            "id": "bbb222", "paused": True, "slideshowActive": True, "nextChangeMs": 0,
            "syncGroup": NAMESPACE, "cacheNamespace": NAMESPACE, "screenName": NAMESPACE,
            "statusUpdatedAtMs": int(time.time() * 1000),
        }))
        self.assertTrue(self.wait_for(lambda: self.qml.state().get("id") == "bbb222", 5), self.qml.state())
        self.assertLess(time.time() - started, 2.0)
        self.assertIs(self.qml.state()["paused"], True)
        self.assertEqual(self.qml.errors(), [])


if __name__ == "__main__":
    unittest.main(warnings="ignore", failfast=False)
