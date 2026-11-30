# Architecture

Wallhaven for Plasma 6 is a **wallpaper plugin** (runs inside `plasmashell`), a **session D-Bus service**, and a **panel plasmoid** that share JSON status/control files.

## Components

| Piece | Path | Role |
|-------|------|------|
| Wallpaper root | `contents/ui/main.qml` | Image layers and transitions, blank/wake recovery, settings watchers, entry points |
| Slideshow engine | `contents/ui/Engine.qml` | API requests and retries, picking, history, seen/blocked ids, offline/local fallbacks, preloading, next/previous |
| D-Bus client | `contents/ui/DBusHelper.qml` | Every call to the helper service; replies unwrapped to plain values |
| API key | `contents/ui/ApiKeyStore.qml` | Key from KWallet held in memory; never written to the config |
| API health | `contents/ui/ApiHealth.qml` | Last result, shared 429 latch, soft-offline entry/exit, quiet outage probe |
| Disk cache | `contents/ui/DiskCache.qml` | LRU slot index, save/prune/pin/evict, size quota, upscale pass |
| Lock screen | `contents/ui/LockScreenSync.qml` | When to sync/repair, last result, one retry |
| Remote control | `contents/ui/ControlBus.qml` + `BusSignals.qml` | Control commands and sync-advance ticks (signals, polling fallback), command dispatcher |
| Spanning | `contents/ui/Span.qml` | One wallpaper across all screens: leader election, announcements, timeouts |
| Session watchers | `contents/ui/SessionMonitors.qml` | Battery, idle, music, weather (each only while enabled) |
| Effects / overlays | `KenBurns.qml`, `StatusBanner.qml`, `AttributionBanner.qml`, `DetailsSheet.qml` | Pan/zoom values and on-desktop UI |
| Pure logic | `contents/code/wallhaven.js` | URLs, picking, cache LRU, presets, migration, bus ingestion (`.pragma library`) |
| Settings | `contents/ui/config.qml` + `Settings*.qml` | `config.qml`: every `cfg_*` (Plasma only looks there), shared functions, Essentials page. One `Settings<Tab>.qml` per tab; tabs reach the rest only through `settings.<member>`. `SettingsSearch.qml` (one per tab) decides which rows show |
| Config schema | `contents/config/main.xml` | All persisted keys (`ConfigSchemaVersion`) |
| D-Bus service | `tools/wallhaven-dbus.py` | File I/O, KWallet, lock-screen sync, upscaler, change signals, MPRIS, KRunner, Variety watch |
| Plasmoid | `plasmoid/contents/ui/main.qml` + `StatusWatcher.qml` | Thumbnail, controls, history, per-monitor picker |
| Control bus | `~/.cache/plasmashell/wallhaven-control.json` | CLI/plasmoid → wallpaper commands |
| Status bus | `wallhaven-status.json` + `wallhaven-status-<ns>.json` | Live ID, thumb, screen, sync group |

Logic stays in a **single** `wallhaven.js` pragma library so Plasma QML can import one module without ES-module bundling.

### How the QML pieces fit

`main.qml` instantiates each component with `host: root` (and `dbus`, `engine` where needed; `Engine` also takes `apiState`, `diskCache`, `controlBus` and `kenBurns`). Components reach the rest of the wallpaper only through `host.<member>`; `main.qml` keeps aliases and thin entry points under the names the engine and the settings dialog (`liveWallpaper.<member>`) already use. `tests/check-qml-refs.py` verifies that every `host.*`, `engine.*`, `dbus.*`, `Wallhaven.*` and `liveWallpaper.*` reference resolves.

## Data flow

1. **Fetch**: `engine.configObject()` → `wallhaven.js` URL builders → `XMLHttpRequest` → `pickWallpaper()` → `displayWallpaper()`.
2. **Cache**: On image ready, `allocateDiskCacheSlot()` (LRU) → `grabToImage` or **curl original** → slot file under cache dir.
3. **Status**: `publishStatus()` → `PublishStatusJson` / `PublishMonitorStatusJson` → status files + `StatusChanged` signal; the plasmoid reloads on the signal.
4. **Control**: plasmoid/CLI/KRunner/MPRIS → helper writes `wallhaven-control.json` and emits `ControlChanged` (a directory monitor covers files written by scripts) → `ControlBus` → `Wallhaven.ingestControlPayload()` → dispatcher.
5. **Settings**: Plasma binds `cfg_Foo` ↔ `main.xml`; the engine follows them through **binding fingerprints** (see below).
6. **Schema**: `migrateConfigurationToV3()` runs once when `ConfigSchemaVersion < 3` (XML default is `0` so upgrades migrate).

### Reacting to settings

KConfig keys are capitalized (`SearchText`). Qt does **not** call `Connections { function onSearchTextChanged() }` for such a key on a property map: no warning, the handler simply never runs (true for `KConfigPropertyMap` on Qt 6.11; `valueChanged` fires for every key on every write, so it is no substitute). Bindings do follow those keys. `main.qml` therefore derives:

- `searchSettingsFingerprint` – every key that changes which wallpapers are fetched. A change arms a 250 ms timer that calls `engine.resetSlideshow()` once per Apply. `resetSlideshow()` records the fingerprint it fetched for; code that writes such a key itself and does not want a refetch (liking a wallpaper, smart colour, trip mode) calls `acknowledgeSearchSettings()`.
- `intervalSettingsFingerprint`, `parallaxSettingsFingerprint`, `watchedSyncGroup`, `watchedUseKWallet`, and `KenBurns.settingsFingerprint` for the rest.

### Signals instead of polling

| Signal (`org.robertsm.Wallhaven`) | Emitted when | Consumer |
|---|---|---|
| `ControlChanged(payload)` | `wallhaven-control.json` rewritten | wallpaper |
| `SyncAdvanced(group, payload)` | `wallhaven-sync-<group>.json` rewritten | wallpaper |
| `StatusChanged(namespace, payload)` | a status snapshot published | plasmoid |

`BusSignals.qml` / `StatusWatcher.qml` use `SignalWatcher` and `DBusServiceWatcher` and are loaded through a `Loader`. `SignalWatcher` exists from Plasma 6.4; on 6.2/6.3 (the minimum, where the module's `asyncCall` API first appeared) the files fail to load and timers poll at the old cadence; with signals the same timers run every 30 s as a safety net. Watermarks (`_lastControlTs`, `_lastSyncAdvanceTs`, epoch ms in `property double`) make a signal and a poll of the same file idempotent.

## D-Bus helpers

| Method | Purpose |
|--------|---------|
| `GetStatus` | Primary `wallhaven-status.json` text |
| `ListMonitorStatuses` | JSON array of per-monitor status snapshots |
| `GetPluginVersion` | Semver string matching `metadata.json` |
| `ListImageFiles(folder, optionsJson)` | Image paths under `$HOME` (depth/exclude options) |
| `GetApiKey` / `SetApiKey(key)` | KWallet read/write (stdin/stdout only) |
| `SyncLockScreen(source, dest)` / `EnsureLockScreen` | Lock-screen copy + `kscreenlockerrc`, under a flock |
| `LinkVarietyCurrent(folder, source)` | `wallhaven-current.jpg` symlink |
| `SyncSystemAccent(kdeColor, gnomeAccent)` | Accent colour to `kdeglobals` / GNOME |
| `StatCacheFiles(pathsJson)` | Sizes of cache files in one call |
| `RunArgv(argvJson)` | Allow-listed argv only: `rm`, `cp`, `curl` (wallhaven.cc → cache), `test`, `stat`, `systemsettings`, `plasma-apply-colors`. **No shell.** |

Slow methods (`RunArgv`, `Upscale`, lock sync, KWallet) run in a worker thread and reply asynchronously, so the service keeps answering.

## Wiring rules (avoid silent no-ops)

1. User toggles need **`property alias cfg_Key`** in their `Settings<Tab>.qml` and the same name forwarded in `config.qml` (`property alias cfg_Key: <tab>Tab.cfg_Key`). `tests/validate-qml.sh` enforces the second half.
2. Search-affecting keys need **`Key: cfg.Key`** in `engine.configObject()`.
3. Async D-Bus replies must use **`dbusReplyAsString` / `dbusReplyIsTrue`** — never bare `String(reply)` (`DBusHelper` does this for you).
4. Settings UI must **bind properties**, not `someFunction()` once.
5. Never two **`visible:`** bindings on the same QML object.
6. Never react to a config key with `Connections { function onFooChanged() }` — it is never called. Add the key to a fingerprint binding.
7. In settings forms, give every wrapping text `Layout.preferredWidth: settings.helpTextWidth` (`root.` in `config.qml`) and every text field `Layout.maximumWidth` of the same. Keep checkbox labels short; they do not wrap. Otherwise the page slides sideways when a field gets focus (`test_forms_fit_the_settings_window`).
8. Settings rows (from a form's first heading on) never set `visible`; `SettingsSearch.qml` does. A row that only makes sense sometimes declares `readonly property bool applies`. Hide an option only if it has **no effect** then, and add `|| settings.searching` (plus `enabled:`) so a search still finds it. Never read another row's `visible`: it is false in closed tabs. Rows are searched automatically; `searchTerms` adds synonyms. Help text goes below its control, labelled `" "`.
9. Code that starts a search **for the user** calls `Wallhaven.applySearchType(configuration, "single")` after `snapshotSettingsForUndo()`, or a schedule or weighted mix keeps deciding. It also calls `endTimeCapsule()`. Automatic changes must do neither; scripts and the helper send `autosearch`, never `search`. A time capsule is never written to the settings: to fetch or pick, read `host.effectiveBrowseMode` and `engine.configObject()`, not `cfg.BrowseMode`. New search settings go into `PRESET_SNAPSHOT_KEYS`, which Undo, presets and sync profiles share.
10. New service behaviour gets its **own D-Bus method**; do not widen `RunArgv`.

`./scripts/check-config-wiring.sh` enforces (2) and warns on (1); `tests/check-qml-refs.py` enforces (6) and dangling references.

## Tests

| Test | Needs | Covers |
|------|-------|--------|
| `tests/test-wallhaven.js` | node | Pure logic |
| `tests/test-control-fanout.py`, `tests/test-variety-dbus.py` | python-dbus | Helper functions (imported, no bus) |
| `tests/test-dbus-service.py` | `dbus-run-session` | Helper methods and signals on a private bus, fake wallet/kconfig |
| `tests/validate-qml.sh` → `tests/check-qml-refs.py` | optional qmllint | Structure, dangling references, dead handlers |
| `tests/test-qml-runtime.py` | PyQt6 or PySide6 + Plasma QML modules | Loads the real wallpaper and plasmoid headless and drives them |
| `tests/test-*-storm.sh`, `test-control-busy-queue.sh` | a deployed, running wallpaper | Live regressions |

The runtime test stubs only the two Plasma host types plasmashell alone can create (`tests/qml-stubs`); the configuration object is a real `QQmlPropertyMap`, the base class of Plasma's.

## Cache file names

`diskCacheNamespace` (the screen name) identifies a monitor on the bus. Cache files use `cacheFileNamespace`, stored once as `CacheFileNamespace`: `Screen.name` can be empty while Plasma starts and changes when connectors do, but the saved index must keep matching its files. Until it is settled (`_cacheNamesSettled`), a missing file never evicts an entry. Reserve a slot only when there is an image to write.

## Spanning

Each screen sizes its `Image` to the whole desktop and offsets it (`imageAreaWidth/Height`, `Span.layout`). The top-left screen leads. Messages go to the control group `span` as **one write for all screens**. Listeners drop any command whose timestamp is not newer than the last one they saw, so the helper issues strictly increasing ones (`next_command_ts()`): a follower answers `next` with `spannext` within the same millisecond.

| Command | From | Meaning |
|---|---|---|
| `spanshow {id,url}` | leader | Show this image (also the leader's 60 s heartbeat) |
| `spanhello` | follower | I am here (heartbeat; links the leader) |
| `spannext` | follower | The user asked for the next wallpaper |

A screen spans only while it has heard from a peer within 150 s. Followers never fetch on their own (`host.spanFollowing` guards in `Engine.qml`) and show the leader's exact URL, not their own cached copy, which may be cropped differently.

## Sync groups

`SyncAdvanceGroup` names a control-bus group. Optional **sync profiles** (`SyncProfilesJson`) store search settings per group; switching groups applies the saved profile. The plasmoid routes commands to the selected monitor’s group.

## Version

Plugin version lives in `metadata.json`, `wallhaven.js` `pluginVersion()`, D-Bus `GetPluginVersion`, and AppStream releases — kept in sync by `scripts/validate.sh`.
