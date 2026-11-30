# Changelog

## 3.9.2 — 2026-11-30

### Fixed
- **Variety watch turned off day/night, weekday/weekend and weighted searches** (since 3.9.1 for the schedules, 3.8.0 for weighted searches) — it sent its search, at every start of the helper, like one the user starts, and those switch to *One search*. The 3.9.1 notes wrongly said Variety never does this. It now sends `autosearch`, which leaves the search type, Undo and time capsules alone. **Update the helper too** (run its setup command again). If your schedule was turned off, choose it again under *Search type*; its searches were kept. The *Apply Variety search* button counts as a search you start
- **Time capsules replaced your search for good** — they also left the browse mode on Search and *Wallpaper of the day* off, and were announced but not used while another search type was on

### Changed
- **Time capsules last one day** — they take over with any search type and browse mode, then your usual search is back. They no longer change your settings, so nothing has to be restored, even if the computer was off at midnight. They start and end within a minute of midnight instead of up to an hour later. Starting a search, or changing the search in the settings, ends the capsule for that day; **Undo** in the panel brings it back after a search. The settings show which capsule is in use. A search replaced by an earlier capsule cannot be recovered

### Tests
- A capsule day with every search type, midnight, restarts, Undo, presets, the settings and Variety watch

## 3.9.1 — 2026-11-30

### Changed
- **A search you start yourself is now always used** — with day/night or weekday/weekend searches on, a search from the panel, KRunner, D-Bus or the command line, a copied search, a saved search or *Similar wallpapers* was stored but not used (*Similar wallpapers* also with a weighted mix). These now switch the search type to **One search**. The other searches are kept, and **Undo** brings the previous type back. Time capsules and Variety never change the search type. A note in the settings says so
- **Presets set the search type**: their own, or One search if they only have a search. Presets with only filters leave it alone

### Fixed
- **The wallpaper could change again by itself within 45 seconds of "next"** — going to the next wallpaper cancels requests that are still running (such as its details, loaded with an API key or attribution on). A cancelled request was taken for a lost connection, so the next connectivity check "reconnected" with a new wallpaper, and Wallhaven was reported as unhealthy. Some requests were also not cancelled at all
- Undo, presets, share links and sync profiles left out weighted searches
- Applying a preset in the settings did not update the weekday/weekend and weighted fields, so **Apply** put the old values back
- Importing a preset from a link can be undone

### Tests
- Cancelled requests are not an outage, real failures still are
- Every search a user can start, with each search type and Undo; time capsules keep the schedule; presets in the settings dialog

## 3.9.0 — 2026-11-30

### Changed
- **All settings is shorter** — options that do nothing while the option they depend on is off are hidden (12 of them on the Slideshow tab), and so are headings with nothing below them. Anything that still has an effect stays visible. No option and no stored setting was removed
- **One "Search type" menu** (One search, Day and night, Weekdays and weekends, Weighted mix) instead of three checkboxes that silently overrode each other. Existing settings are kept: with several on, the menu shows the one in use and changes nothing until you pick another. Essentials says when the search box is not the search in use
- Categories and purity take one row each
- Variety, colors for other programs, network timeouts and bug report tools moved to a folded **Advanced** section under Maintenance
- Short notes explain the difference between saved searches and presets

### Fixed
- **Weighted searches: one search without results could stop new wallpapers** (since 3.8.0) — if it was picked first, nothing new was loaded at login until the next slideshow change, which never came with a manual slideshow; picked later, that change or "next" did nothing. The other searches are now tried at once, each at most once
- **Settings search** — it only knew a fixed list of English words, and many options (most of the Filters tab) ignored it. It now searches the names, descriptions and menu choices on screen, in your language and with or without accents, includes hidden options (greyed out), shows the number of results on each tab and opens one that has some
- The text in the settings search box was saved with the settings, so it could hide options the next time the dialog was opened
- **Offline only**, **Metered network** and **Sync profiles** could not be turned off while greyed out, although they still had an effect; **Preload count** could not be changed without Adaptive preload
- *Collection user* no longer appears for a local folder

### Tests
- What each tab shows, with and without a search, in English and German; clearing a search; the search-type menu with old conflicting settings
- `validate-qml.sh` rejects form rows that set `visible` themselves

## 3.8.0 — 2026-11-30

### Added
- **Visual search in the panel widget** — the grid button next to the search field lists thumbnails; click one to show it without changing your search. Also as `wallhaven-ctl.sh show <id>`. Lists SFW, plus sketchy when that is on; never NSFW, because the API key stays with the wallpaper
- **Weighted searches** (All settings → Wallpapers) — mix searches, e.g. `70|landscape` and `30|space`. The mix is per wallpaper, not per result page
- **Learn from likes** (All settings → Filters) — likes and dislikes change how often similar wallpapers come up instead of adding tags to your search. Search results have no tags, so new results are compared by category and colors, cached ones also by tags. Stored locally, not included in settings exports
- **Span screens** (All settings → Desktop) — one wallpaper across all screens, chosen by the top-left one. Needs the helper and the option on for every screen; a screen that does not hear from the others stays a normal wallpaper
- **Helper setup for KDE Store installs** — the Store package contains the helper but nothing registered it. `tools/install-helper.sh` does (no sudo; `--uninstall` removes it), and the settings dialog shows the exact command with a *Copy command* button and what needs the helper

### Fixed
- **Wallpaper cache lost at login** — cache file names followed the screen name. If that was not known yet when Plasma started, or a connector was renamed, every cached file looked missing and its entry was deleted for good. The name is now stored once and kept, and no entry is dropped before it is known. New setups get their own name, so activities and swapped monitors no longer overwrite each other's files
- **Cache entries without a file, or with another wallpaper's image** — a slot was reserved before the image was captured and stayed reserved when the capture was dropped or the save failed. Cancelling a cache warm-up could leave one too
- **Blank desktop with an empty cache and no network** — the last settings preview is shown until a wallpaper can be loaded
- **The settings page slid in from the right whenever a text field was clicked** (also in 3.7.1) — one long help text in a hidden tab made the fields of every tab wider than the window, so Kirigami tried to scroll to them and sprang back. Help texts and text fields now have a set width; multi-line fields wrap instead of growing with their text
- **Commands lost when sent in the same millisecond** — the helper could give two commands the same timestamp, and screens drop the second as a duplicate. With spanned screens, "next" on a screen other than the main one was sometimes ignored (3 of 14 test runs). The helper now always issues increasing timestamps
- **KRunner never listed the plugin** — its entry was installed to `krunner/dplugins`; KRunner only reads `krunner/dbusplugins`. Fixed in `dev-helper.sh` and all packages
- **The RPM could not be built** — no `Source0`, `%autosetup` expected a top-level directory, and Windows line endings in `wallhaven-preset.desktop` broke RPM's dependency generator
- Windows line endings in 17 files, including the service templates (`.gitattributes` keeps them out; they also broke `wallhaven-bot-example.py` when run directly)

### Changed
- `config.qml` split into one file per tab (`Settings*.qml`): 4396 → about 1600 lines. No setting was renamed or removed

### Tests
- Runtime: late cache name, preview fallback, weighted searches, `show`, learning, visual search, every on/off setting through its tab, and spanning with two wallpaper processes on two virtual screens
- `tests/test-install-helper.sh` (throwaway HOME); the reference checker covers `settings.*` and tab members; packaging checks for `Source0`, line endings and the KRunner directory

## 3.7.1 — 2026-10-16

### Changed
- **Motion effects are visible on the Essentials page** — Ken Burns (slow pan/zoom) and parallax used to be reachable only under All settings, so a zooming wallpaper was hard to trace back to its setting. Essentials now has a *Motion* row with both, and says when Reduced motion overrides them
- The slideshow engine moved out of `main.qml` into `Engine.qml` (with its retry/status timers and preload images); no behaviour change

### Tests
- The runtime tests run on a bus with no service directories, so an installed `wallhaven-dbus.py` (or gvfs) can no longer be D-Bus-activated into them
- New: the wallpaper without the D-Bus helper (a KDE Store install) shows the cached wallpaper at start, and a first login online followed by a restart brings the same wallpaper back from the disk cache (against a local fake wallhaven.cc)

## 3.7.0 — 2026-10-01

### Security
- **KWallet no longer leaks the API key** — the key is read from the wallet over D-Bus (`GetApiKey` / `SetApiKey`) and held in memory only. Before, loading it wrote a plaintext `~/.cache/plasmashell/kwallet-apikey.txt` that was never deleted, copied the key back into the plain wallpaper config on every start, and saving passed it on a `bash -lc` command line. The leftover temp file is removed when the helper starts, and an identical plain-config copy is scrubbed the first time the wallet answers
- **Sync-group profiles no longer store the API key** — saving a profile captured it into `SyncProfilesJson`; it is dropped on save and ignored on apply
- **The D-Bus helper has no shell** — `bash` is gone from `RunArgv`. Lock-screen sync, lock-screen repair, the Variety symlink, accent sync and KWallet are dedicated methods (`SyncLockScreen`, `EnsureLockScreen`, `LinkVarietyCurrent`, `SyncSystemAccent`, `GetApiKey`, `SetApiKey`) that validate their arguments; no script text is accepted from a client any more

### Fixed
- **Settings changed in the dialog did nothing until a manual reload** — every `onSearchTextChanged`-style handler on the wallpaper configuration was dead: Qt never calls per-key handlers for KConfig's capitalized keys. Search, filter, purity, interval, Ken Burns, parallax, sync-group and KWallet settings are now watched through bindings, so they apply as soon as you click Apply (one refetch per Apply, however many keys changed)
- **Resuming from a rule-based pause with only day/night intervals set** did not restart the slideshow timer
- **Lock-screen repair could replace your own lock wallpaper** — on every start and wake it re-pointed the greeter at a Wallhaven copy even on setups that never enabled lock-screen sync. It now only repairs an image this plugin wrote, and leaves another lock-screen wallpaper plugin alone
- **`wallhaven-dbus-write.log` grew without bound** (hundreds of MB): every status publish appended a line. Only rejected writes are logged now, capped at 256 KB, and an oversized log is removed at start
- **A slow download or upscale froze the helper** — `RunArgv`, `Upscale`, lock sync and KWallet calls run off the main loop, so control commands and status keep flowing meanwhile
- **Unplugged monitors lingered** — a status file left by a disconnected screen showed up as a ghost entry in the plasmoid's monitor picker and as a fan-out target nobody listened on. Status files older than 5 minutes are ignored
- **"Offline only" still went online** — with attribution on or an API key set, every displayed wallpaper triggered a tag lookup, also in playlist, trip and metered-cache modes. Cache-only modes make no requests now and use the tags stored with the cached file
- **Arch packages could not be installed** — both PKGBUILDs depended on `plasma-framework` (the KF5 name, no longer in the repos) and on `nodejs` (only the tests use it). They now depend on `plasma-workspace>=6.2`; the RPM spec carries the same minimum
- **`wallhaven-shortcuts` logged a portal error at every login** ("Could not register app ID: App info not found for ''"): it now sets a desktop file name and installs its desktop entry under `applications/` (hidden from menus) as well as autostart
- The settings dialog no longer pings the helper every 4 s while a Wallhaven wallpaper is running; it reads the wallpaper's own state
- `TypeError: Cannot read property 'retryAfterReconnect' of null` when a connectivity check answered after the wallpaper item was destroyed
- Pausing by lock/idle/battery rules now publishes the paused state immediately instead of at the next heartbeat

### Performance
- **No more polling** — the helper emits `ControlChanged`, `SyncAdvanced` and `StatusChanged` signals (including for files written by `wallhaven-ctl.sh` or scripts, via a directory monitor). Per monitor this removes a control-file read every 400 ms, a sync read every 800 ms, a `Ping` + upscaler probe every 5 s and a `GetActive` call every 5 s; the plasmoid drops its two calls per second. Without `SignalWatcher` (older Plasma) the previous polling is used automatically
- Screen lock/unlock comes from `org.freedesktop.ScreenSaver.ActiveChanged`
- The status heartbeat is 30 s instead of 5 s (real changes still publish at once)
- The cache size quota is checked once a minute with a single `StatCacheFiles` call instead of one `stat` process per cached file every 5 s

### Changed
- **`main.qml` split by concern** (6291 → ~4600 lines): `DBusHelper`, `ApiKeyStore`, `ApiHealth` (outage / rate-limit state machine), `DiskCache`, `LockScreenSync`, `ControlBus` + `BusSignals`, `SessionMonitors` (battery, idle, music, weather), `KenBurns`, and the three overlays. Control/sync watermark logic, wallet key resolution and path helpers moved into `wallhaven.js` with unit tests
- Changing the API key refetches only when online; liking a wallpaper or the smart colour filter never replaces the wallpaper on screen
- Removed unused `isSettingsControlCommand`, `writeControlCommand`, `isUpscalerAvailable`, `isUpscalerStatusKnown`
- **Minimum Plasma version is declared as 6.2** (was 6.0): the D-Bus QML API the plugin has long depended on only exists from 6.2, so on older versions it failed to load instead of being refused. Signals need 6.4; 6.2/6.3 use the polling fallback
- Plugin metadata names the author and links the project page instead of wallhaven.cc; descriptions say this is an unofficial client

### Tests
- `tests/test-qml-runtime.py` loads the real wallpaper and plasmoid QML headless against the real helper on a private bus (fake wallet/kwriteconfig, no network) and drives it like the CLI does: signals, polling fallback, cache slideshow, wallet key handling, lock sync, lock/unlock recovery, applied settings, every control command
- `tests/test-dbus-service.py` exercises the helper's methods and signals on a private bus
- `tests/check-qml-refs.py` fails on dangling QML references, missing `liveWallpaper.*` entry points and dead per-key config handlers

## 3.6.0 — 2026-09-27

### Changed
- **Wallpaper settings reorganized** — a short **Essentials** page (source, search, categories, purity, interval, pause rules, transition, lock screen, API key) is the default; **All settings** groups every option into six task-based tabs: Wallpapers, Filters, Slideshow, Desktop, Storage, Maintenance. No option was removed
- Moved misplaced options: day/night, weekday and time-capsule searches and presets now sit with the other wallpaper sources; API key, cache and offline options under Storage; lock screen, panel colors, notifications and multi-monitor under Desktop; blocked IDs next to the tag blocklist
- Renamed duplicate labels (two "Image quality" rows are now **Download size** and **Sharpness**); "Local sorting" only shows for Local folder
- Completed DE/FR/ES/IT/pt-BR/NL/PL translations for new and previously untranslated strings

## 3.5.6 — 2026-09-27

### Fixes
- **Wallhaven Control plasmoid never loaded (since 2.7.0)** — stray `}` closed the header row early (syntax error); also replaced removed `PlasmaCore.IconItem` with `Kirigami.Icon`, qualified `ToolTip` attached props, and anchored the details/history popups to real items
- **Global shortcuts crashed at login** — `wallhaven-shortcuts` built `QAction`s under a `QCoreApplication` (SIGSEGV in Qt 6) and without `objectName`s (KGlobalAccel ignores those); now `QGuiApplication` + named actions
- **Shortcut conflicts** — defaults move from Meta+Alt+←/→/P/R (taken by KWin *Switch Window* and plasmashell *cycle panels*) to **Meta+Ctrl+Alt+←/→/P/R**; untouched old defaults migrate automatically, custom bindings are kept
- **KRunner showed no results** — `Match` returned fields in the wrong order for `a(sssida{sv})`, so every query raised `TypeError`
- **CLI / KRunner / MPRIS non-nav commands did nothing** — with per-screen sync groups, `search`, `like`, `block`, `info`, `copyid`, `pin`, `purity`, `importpreset`… sent to `default` reached no monitor; they now go to the primary screen (`WALLHAVEN_SYNC_GROUP` still overrides)
- **KWallet API key save/load never worked** — `kwallet-query` was called with `-w` as the wallet name; the wallet is positional (`kdewallet`)
- **Copy ID / URL / tags did nothing on Wayland** — clipboard now goes through Klipper over D-Bus (TextEdit fallback)
- **Like / dislike / copy tags / info on screens without an API key or attribution** — tag details are fetched on demand; a slow reply can no longer stamp tags onto a newer wallpaper
- **Metered "cache only" never triggered** — `NetworkInformation.Cellular` is undefined (scoped enum); also honours `isMetered`
- **Opening settings could rewrite the slideshow interval** — the setup-wizard mirror forced 0 → 30 and capped at 240 min
- **`purity 110` / `111` dropped SFW**; bitstrings are parsed per position and junk input is ignored
- **Empty pinned/blocked lists stored `"[]"` as an id**
- MPRIS `Play` / `Pause` implemented (advertised via `CanPlay` / `CanPause`)
- `wallhaven://` preset handler no longer interpolates the URL into Python source; `wallhaven-ctl.sh` gains `block|open|copytags|similar` and optional-arg `copysearch`
- D-Bus-offline banner used a non-existent Kirigami enum; dead curated preset thumbnails replaced
- `validate-qml.sh` now parses QML with Qt 6 `qmllint` when available and rejects Plasma 5 types
- Release tarball no longer ships `tools/__pycache__` bytecode

## 3.5.5 — 2026-09-11

### Fixes
- **Lock screen stuck / sync failed** — D-Bus `RunArgv` allowlist rejected lock sync/ensure scripts that use `$(...)` / `${...}` for safe prune and repair, so greeter `Image=` never updated while grabToImage still wrote orphan lock files
- **Deploy** — `dbus-install` now restarts `wallhaven-dbus.service` so script changes are not left on a stale process (`enable --now` alone does not reload a running unit)

## 3.5.4 — 2026-09-09

### Fixes
- **Blank lock-screen pages** — SyncLockScreen keeps a stable `wallhaven-lockscreen-current.jpg` mirror; every monitor (including those without SyncLockScreen) repairs missing/stale greeter `Image=` from that shared copy on startup, wake, and failed sync
- Config help clarifies one syncing screen feeds all lock pages

## 3.5.3 — 2026-09-08

### Fixed
- **Control-bus next storm** — `_lastControlTs` / sync / slideshow watermarks were `property int` and overflowed epoch-ms values, so a leftover `next` fanout re-fired every 400ms on every monitor; now `double` + stale-command guard
- **Empty-override cache throttle hole** — recovery calls with `statusOverride=""` bypassed the 3s advance throttle and keep-current; throttle now keys off argument presence and returns false (does not burn skip budget)
- **endBusy double-advance** — queued control + sync no longer both flush; `skipForward` clears pendings without re-scheduling
- **Blank reload honesty** — `reloadCurrentImage` fails closed when resolve yields no local source under soft-offline
- **Lock sync on non-origin screen** — SyncLockScreen writes again on any enabled screen (flock serializes)
- **ctl/dbus CLI** — control-file writes no longer corrupt queries or start the D-Bus server; corrupt status JSON no longer crashes MPRIS
- **Stuck soft-offline after 200-while-latched** — API 200 during an active 429 latch no longer leaves `outageOffline` stuck once the latch expires; `resumeonline` force-clears
- **RunArgv hardening** — per-command policies (curl only to `*.wallhaven.cc` into cache; path-bound `rm`/`cp`/`test`/`stat`; deny free-form `bash -lc` unless allowlisted); control command names/queries sanitized
- **Plasmoid countdown** — deadline-based timer; no more frozen countdown / false “engine idle?”
- **SyncAdvance echo storm** — followers call `skipForward(true)` and never rebroadcast
- **Stuck non-429 soft-offline** — quiet `/api/v1` probe on backoff clears outage (favicon still never clears it)
- **Dropped next/prev/reload** — queue while `engine.busy` and flush in `endBusy`
- **Keep-current honesty** — soft-offline paths use `wallpaperIsVisible()`; recovery cache advances are throttled without burning the skip budget
- **Warm/original curl** — require RunArgv `ok` + non-empty file before indexing; allowlist `curl` on the D-Bus helper
- **Lock screen sync** — flock + age-gated prune; one retry for the same wallpaper id; SyncLockScreen works on any enabled screen

### Tests
- Expanded reliability symbol smoke; live sync-storm, busy-queue, and control-ts-storm scripts; CI runs reliability-smoke + control fanout

## 3.5.2 — 2026-09-08

### Fixed
- **Blank main monitor** — hard-reload `file://` textures after sleep/unlock (same-path Image reassign was a no-op); stop stuck fade-through-black overlays; blank-frame watchdog; second-chance paint after login settle
- **Error banner, blank forever** — image Error/hung Loading heal via watchdog; error-cap paths bootstrap cache instead of leaving an empty desktop
- **Offline keep-current** — only keep the current URL when it is actually visible; otherwise cycle cache
- **Sync-advance while busy** — queue the tick and apply it in `endBusy` instead of dropping it
- **Failed transition wipe** — wait for Image.Ready before crossfade/slide/zoom/fade-black; abort keeps the last good layer
- **Empty filters / bad API key** — still paint from cache when the scene would otherwise stay blank
- **Pause/resume fan-out** — idempotent pause/resume (no more toggle desync across monitors)
- **Control bus `default` nav** — nav commands with group `default` reach isolated per-screen groups; status filename namespaces backstop fan-out
- **Lock screen sync OK** — `RunArgv` reports shell exit status; sync failure is recorded instead of always success
- **Lock screen intermittent** — serialize syncs with `flock`, age-gated prune so overlapping runs cannot delete the active file, sync from the visible frame immediately (don’t wait on disk-cache), and retry once on failure
- **Offline cache storm** — under 429/soft-offline, never paint remote thumbs; skip ids with no local file; throttle error-driven advances; blank recovery reloads current only; Ready no longer clears the offline skip budget unless the hit was local
- **Retry while busy** — deferred fetch retries re-arm instead of being discarded

## 3.5.1 — 2026-09-06

### Fixed
- **Rate-limit wallpaper storm** — 429 retries no longer `skipForward` through cache; shared cooldown latch; attribution probes cannot clear rate-limit soft-offline; uncross sync groups when sync-advance is off
- **Portrait/views repeats** — keep seen IDs across routine resets; cache picks skip recently shown IDs; softer Prefer Sharp weighting
- **Lock-screen sync flakiness** — unique per-wallpaper lock image path so Plasma reloads instead of caching the old file
- **Blank after sleep/login** — bootstrap from cache on start; detect resume/unlock and reload GPU textures; reconnect without advancing into a flaky fetch

## 3.5.0 — 2026-09-06

### Added
- **Multi-monitor trust** — settings and plasmoid show each screen’s sync group/search; copy search to other screens without clobbering via shared default
- **Trip warm polish** — warm progress in banner/plasmoid/settings, cancel warm, cache fill % toward trip target
- **Locales** — Portuguese (Brazil), Dutch, and Polish catalogs
- **Regression harness** — control-bus isolation + notify throttle unit coverage; Python fan-out tests

### Fixed
- **Crossed sync-group search bleed** — search/purity/settings match sync group only (not screen namespace), so swapped group names no longer overwrite sibling monitors

### Changed
- Status bus publishes search text, warm progress, and trip cache fill
- Store/Flathub/AUR docs updated for 3.5.0

## 3.4.1 — 2026-09-04

### Fixed
- **Notification flood** — filter/retry/offline messages stay on the desktop banner; throttle tray notices; actions only on non-error notifications
- **Multi-monitor search overwrite** — each screen uses its own sync group (screen name); search/purity no longer broadcast to every display
- **Control-bus fan-out** — next/pause/reload still reach all screens via a command batch; searches stay targeted

## 3.4.0 — 2026-09-04

Daily-driver reliability: auth UX, cache health, plasmoid controls, and trip mode.

### Added
- **API auth UX** — treat 401/403 as bad key (not outage); key last-4 + KWallet status; clear/test key from settings and plasmoid
- **Cache quota & warm** — optional MB limit, prune unpinned, warm-cache prefetch, trip mode (warm then cache-only for N hours)
- **Plasmoid daily controls** — search history chips, saved searches, SFW/Sketchy/NSFW toggles, copy ID/URL, stale-engine watchdog
- **Notification actions** — Next / Pause / Open on desktop notifications
- **Settings undo** — snapshot before purity/search/trip changes with one-click restore

### Fixed
- Clearer API health messaging for unauthorized vs outage failures
- Restore D-Bus `readFile` helper so control-bus commands (next/search/trip/…) reach the wallpaper engine again

### Changed
- Status bus includes search history, saved searches, purity flags, trip mode, and status clock
- Store/Flathub/AUR docs updated for 3.4.0

## 3.3.1 — 2026-09-03

### Fixed
- **API key corruption** — KWallet load no longer writes `Plasma::DBusPendingReply(…)` into `ApiKey` (caused persistent Wallhaven 401s); bad keys are scrubbed on startup and omitted from API URLs

## 3.3.0 — 2026-09-03

Offline depth, multi-monitor control, and settings profiles.

### Added
- **Offline tag filter** — cycle only cached wallpapers matching tag words (`OfflineTagQuery`)
- **Cache browser filters** — filter by id/tag/category, pinned-only, and edit tags per entry
- **Multi-monitor plasmoid list** — see each screen’s wallpaper ID; focus or pause per sync group
- **Desktop / offline presets** — one-click profiles beside laptop mode
- **Searchable preset gallery** — find bundled presets by name/search text; saves stamp SampleWallpaperId
- **API outage soft-offline** — latch on 502/503/504 (and exhausted 5xx/timeouts): pause retries, cycle cache, auto-resume when Wallhaven returns; settings + plasmoid show **API down · N cached**

### Fixed
- Strip `file://` from cache/KWallet/lockscreen/`RunArgv` paths so shell tools never see URLs
- Keep error banner visible while falling back to disk cache on request failures

### Changed
- Setup/Simple tips mention offline playlist, local playlists, and smart offline
- Expanded DE/FR/ES/IT translations; Store/Flathub/AUR docs updated for 3.3.0

## 3.2.0 — 2026-09-02

Distribution polish and smarter offline/local control.

### Added
- **Cache tags** — wallpapers store tags in the disk-cache index for day/night smart offline matching
- **Named local playlists** — save/apply/delete folder + depth/exclude/sort presets (`LocalPlaylistsJson`)
- **Plasmoid polish** — compact status tooltip (ID/countdown/API/lock sync), Wallpaper settings menu, lock-sync line, larger history scrubber

### Changed
- Day-aware offline uses stored cache tags + day/night search words
- Expanded DE/FR/ES/IT catalog translations for 3.1/3.2 UI strings
- AUR workflow default and Store/Flathub docs updated for 3.2.0

## 3.1.0 — 2026-08-31

Daily-driver control and local/offline polish.

### Added
- **Plasmoid compact mode** — prev/next/pause on the panel; full view adds search box and pin/unpin
- **Local folder options** — max depth, exclude substrings, ascending/descending/shuffle via Local sorting
- **Day-aware smart offline** — bias cache picks by day/night categories (`SmartOfflineDayAware`)
- **Preset gallery tiles** — accent/sample thumbs in the Filters preset browser
- **Lock-screen sync status** — last sync time/path in Playback settings
- **pin / unpin** control-bus commands (`wallhaven-ctl`, plasmoid)

### Changed
- Simple mode hides API sorting, KWallet helpers, and Test search (API key stays available)
- `ListImageFiles` accepts depth/exclude options JSON; AUR workflow default version updated
- Flathub / Store docs updated for 3.1.0

## 3.0.1 — 2026-08-28

### Fixed
- **KWallet after schema migrate** — upgrades that enable `UseKWalletForApiKey` now load the key after migration
- **Bug-report exports** — GitHub issue / debug bundle always scrub the API key
- **CI** — `validate-qml.sh` requires 3.0 config keys (`ConfigSchemaVersion`, `SettingsUiMode`, …)

## 3.0.0 — 2026-08-28

Major UX and distribution milestone.

### Added
- **Simple / Advanced settings** — Filters and Advanced tabs hide in Simple mode; Playback keeps interval, pause, and reduced motion
- **Config schema v3** — `ConfigSchemaVersion` migration sets Simple UI, scrub-on-export, and smart-offline defaults for upgrades
- **Local folder** browse mode — cycle JPG/PNG/WebP under a home folder (folder picker + D-Bus `ListImageFiles`)
- **Smart offline** — prefer pinned / higher-resolution cache entries in playlist and offline modes
- **Reduced motion** — accessibility toggle disables Ken Burns and parallax
- **Export privacy** — scrub API key from settings / bug-report exports by default (`ScrubSecretsOnExport`)
- **Typed D-Bus status** — `GetStatus`, `GetPluginVersion`, `ListMonitorStatuses`, `ListImageFiles`
- **Per-monitor plasmoid** — status files per cache namespace; monitor picker routes next/prev to that sync group

### Changed
- Settings export snapshot version **6**
- Plugin version **3.0.0** across metadata, packaging, AppStream, and D-Bus

## 2.9.1 — 2026-08-27

### Fixed
- **Blank wallpaper settings panel** — `config.qml` set `visible` twice on the browse-mode combo (QML aborts the whole config UI). CI now fails on duplicate `visible:` in the same object.

## 2.9.0 — 2026-08-27

Settings discovery, offline playlist, richer details, and safer API keys.

### Added
- **Settings filter** — Form rows hide via `rowVisible` / keyword match across Source, Filters, Playback, and Advanced
- **Offline playlist** browse mode — cycle disk cache (optional pinned-only) with no network fetches
- **Collection URL + name filter** — paste `wallhaven.cc/collections/user/id` and filter loaded collections by label
- **Wallpaper details sheet** — desktop overlay (click attribution or Wallpaper Info); plasmoid details popup
- **API health** — live status / rate-limit counters in Diagnostics and plasmoid
- **KWallet save** — button to store the API key; new installs default to load-from-KWallet; `docs/KWALLET.md`

### Changed
- Status bus JSON includes details, resolution, purity, category, browseMode, and apiHealth

## 2.8.0 — 2026-08-26


Distribution polish and the remaining 2.7 follow-ups.

### Added
- **Offline CI smoke** — `scripts/smoke-offline.sh` validates ctl/help, D-Bus Python parse, and optional live Ping
- **Collections by username** — browse a user’s public collections without only using the API-key owner list
- **HTTP/JSON preset import** — `https://…/preset.json` (or export snapshot) in addition to `wallhaven://preset/…`
- **Laptop mode** — one-click power-saving preset (metered cache, battery/idle pause, lighter effects)
- **Wallpaper info** — desktop Wallpaper Action, plasmoid menu, and `wallhaven-ctl.sh info`
- **Per-screen sync group** — button sets sync group to this monitor’s cache namespace and saves a profile
- **Bug report file export** — write the debug bundle JSON from Diagnostics
- **Seen history UI** — show remembered ID count and clear button (history now keeps up to 2000 IDs)

### Fixed
- **Config wiring audit** — recognizes `property string cfg_*` (and other typed) bindings; missing bindings are errors, not warnings
- **Settings filter keywords** — idle / upscaler / laptop / seen / bug / http discovery terms

### Changed
- Lock-screen sync help text clarifies desktop-only effects vs static image copy
- Store/Flathub docs call out the 2.8.0 upload checklist

## 2.7.0 — 2026-08-25

Hardening, UX polish, and opt-in 2.7 features.

### Added
- **Config wiring audit** — `scripts/check-config-wiring.sh` fails CI when search-affecting keys are missing from `engine.configObject()` or lack `cfg_*` bindings
- **Preset browser** — browse bundled curated/community presets from settings; exports use full preset snapshots via `buildPresetSnapshotFromCfg()`
- **More like current** — new browse mode issues `like:<id>` searches from the current wallpaper
- **Cache original download** — optional `curl` fetch of the full-resolution file when writing disk cache (`CacheDownloadOriginal`)
- **Idle slideshow pause** — optional pause after N minutes of session idle (`PauseOnIdleEnabled` / `IdlePauseMinutes`)
- **Sync profiles** — save and auto-apply search settings per control-bus group (`SyncProfilesEnabled` / `SyncProfilesJson`)
- **Panel blur strength** — optional blur amount passed to panel tint metadata
- **Offline notification** — toast when offline-only mode has no cached wallpapers left
- **Plasmoid** — tag line under thumbnail; "Recent wallpapers…" in the context menu
- **Docs** — `docs/SMOKE.md`, `docs/ARCHITECTURE.md`, `docs/FLATHUB.md`
- **Setup wizard** — live D-Bus, upscaler, and shortcuts status; music-reactive warns when Ken Burns is off

### Changed
- Cache list in settings auto-refreshes when disk cache entry count changes
- Flatpak manifest adds ScreenSaver and login1 D-Bus talk permissions for idle/lock detection

## 2.6.2 — 2026-08-23

### Fixed
- **Prefer sharper matches was a no-op** — the toggle never reached `pickWallpaper` because `PreferSharpMatches` was omitted from `engine.configObject()`
- **Weather-reactive search was a no-op** — `WeatherReactiveEnabled` / `WeatherTagCache` were written by the weather poll but never passed into search query building
- **Music-reactive pacing** — MPRIS `PlaybackStatus` replies were compared with bare `String(status)`, which fails when PDBus wraps the value; now uses `dbusReplyAsString`
- **Screen-lock pause** — `GetActive` replies now go through `dbusReplyIsTrue` so a wrapped false does not look locked forever
- **Like / favorite tags** — changing `TagFavoritesJson` now resets the slideshow so boosted tags affect the next search
- **Settings JSON fields** — tag blocklist, favorite tags, collection rotation, time capsules, and saved presets use `cfg_*` bindings (Plasma Apply/load) instead of one-shot reads from `wallpaperConfiguration`
- **Plasmoid history/status** — `ReadTextFile` replies are unwrapped before `JSON.parse`, so the recent-wallpapers popup and status thumb no longer stay empty when PDBus wraps the string

## 2.6.1 — 2026-08-21

### Fixed
- **Settings D-Bus banner stayed up while the service was running** — two stacked bugs. The settings page called `isDbusServiceAvailable()` once (QML does not re-run that). Worse, `wallhaven-dbus.py` constructed `dbus.service.BusName(...)` as temporaries; dbus-python releases a well-known name when that object is garbage-collected, so systemd showed the unit `active` while `org.robertsm.Wallhaven` was gone from the session bus. Names are now held for the process lifetime, the unit is `Type=dbus`, and settings pings the service directly.
- **Disk cache is rolling again** — the slot count is a ceiling, not a permanent set of N images. Once full, the least-recently-used unpinned wallpaper is aged out so new downloads keep replacing old ones. Revisiting a cached wallpaper (or writing it again) marks it recently used so it stays. Pinned slots are still never evicted.
- **Upscaler status stuck on "Checking…"** — settings called `isUpscalerStatusKnown()` once (QML does not re-run that after the async D-Bus reply). It now binds live wallpaper properties and polls `UpscalerAvailable` itself, same pattern as the D-Bus banner ping.
- **Wallpaper history gallery empty** — the settings "Recent" row used a zero-height `GridView` and read `WallpaperHistoryJson` from a config object the dialog often never loads. It now pulls history from the live wallpaper (same pattern as the cache list), keeps a `cfg_WallpaperHistoryJson` binding, and shows an empty-state message instead of a blank label.

## 2.6.0 — 2026-08-21

Sharper wallpapers and a more honest D-Bus layer: three opt-in image-quality features on top of the existing search/render/cache pipeline, plus six correctness fixes found in a follow-up bug-hunting pass over 2.5.0.

### Added
- **Prefer sharper matches** — optional bias for random wallpaper selection toward images that fit your screen's resolution and aspect ratio without heavy upscaling or cropping, instead of picking uniformly at random (`Search → Other → Prefer sharper matches`, off by default)
- **Image enhance** — optional brightness/contrast/saturation adjustment applied at render time via `QtQuick.Effects.MultiEffect`, purely client-side on top of the existing crossfade/Ken Burns/parallax pipeline; the cached file on disk is untouched (`Effects → Image enhance`, off by default)
- **External upscaler hook** — when disk cache and the new "Upscale low-res" option are both enabled, a wallpaper whose native resolution genuinely falls short of your screen is run through `realesrgan-ncnn-vulkan` (if it's on your `PATH`) right after it's written to the disk cache, replacing the cached copy in place; later views of that same cached wallpaper (repeats, lock-screen sync, history scrubber, Variety symlink) get the upscaled version. Two new D-Bus methods (`UpscalerAvailable`, `Upscale`) back this from the service side, path-validated the same way as the existing file methods, with a 120s timeout and an atomic temp-file swap so a failed or interrupted run never corrupts the cache. No upscaler installed, or the setting off, means exactly today's plain-scaled behavior (`Performance → Upscale low-res`, off by default)
- **Upscaler visibility** — settings now show whether `realesrgan-ncnn-vulkan` was actually detected (`Performance → Upscaler status`), and a new "Re-upscale cached wallpapers" button retroactively applies the upscaler to wallpapers already sitting in the disk cache from before the setting was turned on. Backed by a new per-entry native-resolution record in the disk-cache index (`DiskCacheIndexJson`'s `dimensions` map, captured once at cache-write time); entries cached before this tracking existed have no recorded resolution and are skipped rather than guessed at
- 5 new pure-function unit tests covering the selection/enhance/upscale/dimension-tracking logic (`tests/test-wallhaven.js`), plus 2 new Python tests for the upscaler-detection helper (`tests/test-variety-dbus.py`)

### Fixed
- **System theme sync** — was writing a raw `#RRGGBB` string to both targets, which neither accepts: `kdeglobals`' `AccentColor` needs KConfig's `r,g,b` decimal `QColor` format, and GNOME's `accent-color` is a fixed 9-name enum. Both syncs silently no-op'd; now the hex is converted to KConfig RGB and mapped to the nearest named GNOME accent
- **"Small" image quality** — the low-bandwidth setting was preferring `thumbs.large`/`thumbs.original` over the actual `thumbs.small` thumbnail, so it rarely downloaded anything smaller than the default; `thumbs.small` is now tried first
- **Overlapping transitions** — starting a new wallpaper change (manual next/prev, a short slideshow interval, or a control-bus command) before the previous crossfade/slide/zoom animation finished left two `ParallelAnimation`s fighting over the same opacity/transform properties, and could clear a layer's image mid-fade; in-flight transitions are now stopped before a new one starts
- **Pinned disk-cache slots** — once every disk-cache slot was pinned, downloading a new wallpaper would silently evict a pinned one anyway (unpinning it) instead of just skipping the cache write; `allocateDiskCacheSlot` now refuses to evict a pinned slot
- **D-Bus availability detection** — `isDbusServiceAvailable()` called `PDBus.SessionBus.nameHasOwner(...)` as if it were a synchronous getter; that's not part of the QML D-Bus API (every other call in this codebase is async via `dbusMessage()`/`asyncCall()`), so the check silently always came back unavailable. The "D-Bus service is not running" settings banner and the Variety preview/apply buttons could stay stuck offline even with `wallhaven-dbus.service` actually running. Now backed by a periodic async `org.freedesktop.DBus.NameHasOwner` call, same pattern as the music-reactive MPRIS poll
- **"Pause when inactive"** (now "screen lock pause") — checked `Qt.application.state !== Qt.ApplicationActive`, which reflects window focus for a normal top-level app; this wallpaper's QML runs inside plasmashell's own desktop view, which doesn't gain/lose focus the way a regular window does, so the check was never a reliable read on whether anyone was actually looking at the session. Now polls the standard `org.freedesktop.ScreenSaver.GetActive` D-Bus method (the same interface kscreenlocker and every other screensaver-aware Linux app use to publish lock state), so the slideshow now actually pauses when the screen locks and resumes on unlock

## 2.5.0 — 2026-08-19

Fun release: seven playful additions layered on the existing search, tagging, and control-bus infrastructure. All opt-in and off by default.

### Added
- **Swipe-to-rate** — drag the panel widget thumbnail right/left (or use its menu) to like/dislike the current wallpaper; like boosts its tags into your favorites, dislike mutes them into the blocklist
- **Music-reactive pacing** — Ken Burns panning speeds up while any MPRIS media player on the session bus is playing (`Effects → Music-reactive pacing`)
- **Weather-reactive search** — biases the search query toward rain/snow/storm/clear-sky tags using free, keyless Open-Meteo geocoding + forecast for a city or `lat,lon` (`Effects → Weather-reactive search`)
- **History scrubber** — the panel widget gets a "Recent wallpapers" popup to jump back to any of the last dozen wallpapers, backed by a new `wallhaven-history.json` status file
- **Time capsules** — schedule a search to kick in automatically on a date; `MM-DD` repeats yearly (birthdays, holidays), `YYYY-MM-DD` fires once (`Schedule → Time Capsule`)
- **System theme sync** — auto panel accent now optionally also pushes the wallpaper's accent color to GTK apps (`gsettings`) and `kdeglobals` directly (`Effects → System theme sync`)
- **Milestone toasts** — optional notifications for wallpaper view-count milestones (10, 50, 100, …) and daily viewing streaks (`Effects → Milestone toasts`)
- **D-Bus `CommandWithQuery`** — generic control-bus method backing the history scrubber; `wallhaven-ctl.sh history <id>`, `wh like`, and `wh dislike` also added
- 6 new pure-function unit tests covering the above (`tests/test-wallhaven.js`)

### Fixed
- **History scrubber image quality** — recalling a wallpaper that had aged out of the disk-cache LRU now fetches the full-resolution image instead of silently falling back to a small thumbnail
- **Settings export/import** — the six new v2.5.0 toggles/fields were missing from the export snapshot and are now included
- **`wallhaven-ctl.sh like`/`dislike`** — could hang or error when falling back to the Python D-Bus helper directly (missing from its CLI allow-list); fixed
- **Plasmoid swipe gesture** — no longer opens the wallpaper's browser page as a side effect when swiping while the D-Bus service is offline

## 2.4.0 — 2026-08-18

Bugfix release: settings actions that looked like no-ops, plus cache and filter correctness.

### Fixed
- **Import curated/community presets** — load bundled packs from JS instead of blocked local XHR
- **Apply selected preset** — updates form fields, fills omitted category flags, and reloads the wallpaper
- **Per-screen disk cache** — cache files are namespaced by monitor so People-off screens cannot show another screen’s people wallpaper
- **Parallax** — slow pan actually moves (no longer cancelled by `anchors.centerIn`); Ken Burns pan works too
- **Lock screen sync** — writes Plasma 6 `org.kde.image` Image keys and a stable copy, including cache hits
- **Variety symlink** — updates on cache hits, not only first download
- **Client-side filters** — drop people/sketchy/NSFW results that miss the API or cache metadata

### Changed
- Bundled curated/community presets now set category flags explicitly (People off)

## 2.3.0 — 2026-08-14

Store-ready release: shortcuts build fix, Italian i18n, control docs, and distribution polish.

### Added
- **Italian UI translation** — full ~415 string catalog (`po/catalog/it.json`)
- **Control guide** — `docs/CONTROL.md` (plasmoid, shortcuts, KRunner, D-Bus)
- **KDE Store guide** — `docs/KDE_STORE.md` with screenshot checklist and submission steps
- **Settings filter hint** — message when no settings match the filter query
- **Variety D-Bus tests** — `tests/test-variety-dbus.py` for config parsing
- **Desktop screenshot helper** — `scripts/capture-desktop-screenshot.sh` (spectacle)
- **PKGBUILD shortcuts** — `PKGBUILD.release` builds and ships `wallhaven-shortcuts` + autostart
- **Neon CI** — container job builds shortcuts and runs variety tests

### Fixed
- **KGlobalAccel build on Arch** — per-component `KF6GlobalAccel` CMake finds (no umbrella `KF6` module path)
- **`install-shortcuts`** — dependency hints, clean rebuild dir, clearer errors

### Changed
- **Real desktop screenshot** — `screenshots/desktop-wallpaper.png` captured from live session (1280×720)
- **Release tarball** — includes `docs/` directory

## 2.2.0 — 2026-08-14

Discoverability and control release: shortcuts, Spanish i18n, plasmoid polish, Variety watch, and distribution CI.

### Added
- **Spanish UI translation** — full ~409 string catalog (`po/catalog/es.json`)
- **KGlobalAccel shortcuts** — `tools/wallhaven-shortcuts` + `dev-helper.sh install-shortcuts` + autostart desktop
- **Variety watch mode** — optional live import when `variety.conf` search changes (D-Bus service + settings toggle)
- **Plasmoid v3** — click thumbnail to open page, similar/block/copy menu, offline icon + help action
- **Settings D-Bus banner** — top-level warning when `wallhaven-dbus.service` is not running
- **Flatpak manifest validation** — `scripts/validate-flatpak.sh` + CI smoke job
- **CONTRIBUTING.md** — translator workflow and locale registration steps
- **Control bus `similar` command** — plasmoid and external tools can trigger similar-wallpaper search

### Changed
- **`fill-de-po.py`** — thin wrapper delegating to unified `fill-po.py`
- **Settings filter bar** — always visible at top of configuration panel
- **Release CI** — sync-i18n on tag builds; packaging smoke includes Spanish `.mo`

## 2.1.0 — 2026-08-14

Polish release: i18n expansion, store assets, control UX, and packaging automation.

### Added
- **French UI translation** — full ~406 string catalog alongside German
- **Unified i18n pipeline** — `scripts/fill-po.py` replaces locale-specific fillers; `sync-i18n.sh` runs coverage checks
- **KDE Store screenshot gallery** — six 1280×720 assets + AppStream multi-screenshot metadata
- **Plasmoid local cache thumbnail** — status bus publishes `localThumbUrl` from on-disk wallpaper
- **D-Bus offline hints** — Variety bridge and plasmoid show when `wallhaven-dbus.service` is not running
- **Packaging smoke CI** — `scripts/validate-packaging.sh` + PKGBUILD `--nobuild` against release tarball
- **AUR on release tags** — `aur-publish.yml` triggers automatically when `AUR_SSH_PRIVATE_KEY` is set
- **Screenshot generator** — `scripts/generate-screenshots-from-preview.sh` for placeholder store assets
- **Preset handler helper** — `dev-helper.sh register-preset` registers `wallhaven://` MIME handler

### Changed
- **Variety apply** — separate D-Bus availability check before reading Variety config
- **Release tarball** — includes `screenshots/` and compiled French `.mo` files

## 2.0.0 — 2026-08-14

Stable milestone release of the Wallhaven KDE Plasma 6 port.

### Added
- **Variety search preview** — inspect `image_fetch_search` before applying in settings
- **AppStream screenshots** — KDE Store / Discover metadata with preview image
- **Complete Flatpak manifest** — krunner, notifyrc, locales, preset handler, D-Bus permissions
- **Stable AUR PKGBUILD** — `packaging/PKGBUILD.release` for tarball releases
- **`wallhaven-ctl.sh importpreset`** — CLI preset URL import via control bus
- **i18n coverage check** — `scripts/check-i18n.sh` validates shipped translations
- **KRunner French** — translated desktop entry strings

### Changed
- **2.0 stability** — production-ready packaging, CI, and release automation
- **Bug tracker URL** — points to the canonical GitHub repository

## 1.8.0 — 2026-08-14

### Added
- **D-Bus `AppendTextFile`** — rotated debug log writes without shell Python one-liners
- **Settings import via D-Bus** — JSON import from any file under `$HOME` (not blocked XHR)
- **Debug log preview** — show recent log lines from Advanced settings
- **Slideshow rules auto-resume** — resumes when battery/activity conditions clear
- **Complete packaging** — `.mo` locales + systemd user unit for D-Bus service
- **KRunner German** — translated desktop entry strings
- **GitHub issue template** — structured bug reports

### Fixed
- **Attribution overlay** — corner placement no longer uses conflicting anchors or full-width bars
- **Plugin version** — debug bundle reads version from `wallhaven.js` / metadata sync

## 1.7.1 — 2026-08-14

### Fixed
- **Plasmashell crashes** — replace unavailable QML `Process` with D-Bus helper (`WriteTextFile`, `RunArgv`)
- **Empty settings panel** — inline setup wizard instead of broken `Kirigami.OverlaySheet` with invalid `preferredWidth`
- **Local file reads** — route control bus, cache, battery, Variety, and debug log through D-Bus `ReadTextFile` (XHR `file://` disabled in plasmashell)
- **Cache image URLs** — avoid double `file://` prefix on disk cache paths
- **Status banner layout** — remove conflicting horizontal center anchor

## 1.7.0 — 2026-08-14

### Added
- **Full German translation** (~390 UI strings) with extract/sync/compile pipeline
- **Variety bridge `--apply`** + settings button to push Variety search to Wallhaven
- **Live MPRIS metadata** — D-Bus watches status file for KDE Connect/media UI updates
- **Screenshot capture v2** — guided 6-shot checklist for KDE Store assets
- **Complete packaging** — PKGBUILD/RPM install locale, metainfo, notifyrc, tools, preset handler
- **AUR publish workflow template** (manual trigger + SSH secret)

### Fixed
- **i18n extract** no longer embeds source file paths in msgids

## 1.6.0 — 2026-08-14

### Added
- **Full MPRIS** (`org.mpris.MediaPlayer2.wallhaven`) for KDE Connect/media keys
- **`wallhaven://preset/` URL handler** + import from settings
- **KRunner extras** — open, block, copy tags
- **Plasmoid context menu** — open, block, copy tags
- **Auto panel accent** via `plasma-apply-colors`
- **Smart color search** from wallpaper palette
- **Favorite tags** boosted in search queries
- **Slideshow rules** — pause on low battery or inactive session
- **GitHub issue template** in debug bundle
- **Performance metrics** in status + debug export
- **Community presets** pack + variety bridge script
- **Packaging stubs** — AUR PKGBUILD, RPM spec
- **Screenshot capture script** + Neon nightly CI extension

## 1.5.0 — 2026-08-14

### Added
- **Setup wizard** on first run (API key, search, interval, curated presets)
- **Settings filter** search box across tabs
- **Wallpaper of the day** mode (toplist / 24h)
- **Favorites auto-refresh** interval
- **Debug log** + copy debug info bundle
- **Cache manager** with pin/unpin/evict (LRU respects pins)
- **Adaptive preload** count (network/metered aware)
- **WebP** file type filter
- **Curated presets** pack + import + share URL (`wallhaven://preset/…`)
- **KRunner** plugin (`wh next`, `wallhaven search …`)
- **D-Bus player API** at `/Player` (Next/Previous/PlayPause/Metadata)
- **Variety watch** script (`inotifywait`)
- **Webhook bot example** for automation
- **Plasma shortcuts** documentation
- Nightly CI workflow + QML smoke tests

## 1.4.0 — 2026-08-14

### Added
- **Tag blocklist** (local `-tag` exclusions in search)
- **Weekday/weekend schedule** searches
- **Multi-collection rotation** (cycle collections on advance)
- **Wallpaper history gallery** in settings
- **Lock screen sync** when caching wallpapers
- **Slide, zoom, random** transition modes + **parallax** offset
- **Panel tint metadata** JSON for external theming
- **Variety folder symlink** (`wallhaven-current.jpg`)
- **Plasmoid v2** — thumbnail, pause state, countdown
- **D-Bus control** (`tools/wallhaven-dbus.py`)
- **Global shortcuts helper** (optional KGlobalAccel C++ tool)
- **Variety sync** and **panel tint** helper scripts

## 1.3.0 — 2026-08-14

### Added
- **Similar wallpapers** desktop action (`like:` search)
- **File type filter** (JPEG/PNG), **search test**, **API key validation**
- **Wallpaper details panel** in settings preview
- **Interval jitter** and separate **day/night slideshow intervals**
- **Fade-through-black** transition mode
- **Attribution** corner, auto-hide, and font scale options
- **Control bus** (CLI + plasmoid), **multi-monitor sync advance**
- **Wallhaven Control** panel plasmoid and `tools/wallhaven-ctl.sh`
- **Metered network** cache-only mode (cellular)
- **KWallet** API key loading
- **Variety metadata** JSON export
- **Settings export to file**
- Flatpak manifest, translation compile script

## 1.2.0 — 2026-08-14

- Copy tags/URL, blocklist, presets, import/export, offline-only, rate-limit headers

## 1.1.0 — 2026-08-14

- Collection picker, pause, offline fallback, dual preload, shipping polish

## 1.0.0 — 2026-08-11

- Initial Plasma 6 release
