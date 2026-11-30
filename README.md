# Wallhaven — KDE Plasma 6 Wallpaper

Fetch and cycle wallpapers from [wallhaven.cc](https://wallhaven.cc) on KDE Plasma 6: search, collections, favorites, slideshow effects, offline cache, presets, and full control from the panel, keyboard, KRunner, or D-Bus.

**Current version:** 3.9.2  
**KDE Store / OpenDesktop:** [Wallhaven Extended (p/2368647)](https://www.opendesktop.org/p/2368647/)  
**Releases:** [GitHub Releases](https://github.com/doodersrage/wallhaven-plasma-6-plugin/releases)

---

## Features

| Area | What you get |
|------|----------------|
| **Browse** | Search, weighted search mix, visual search in the panel, more-like-current (`like:id`), collections (URL paste + name filter), favorites, offline playlist, **local folder** |
| **Filters** | Categories, purity, resolution, ratio, color, file type, tag blocklist / favorites, prefer sharper matches, optional learning from likes (local only) |
| **Slideshow** | Interval + jitter, day/night and weekday/weekend searches, time capsules, pause on lock / idle / low battery |
| **Effects** | Crossfade and other transitions, Ken Burns (optional music-reactive pacing), parallax, image enhance, panel tint / accent, **reduced motion** |
| **Cache** | Rolling LRU disk cache, per-monitor namespaces, pin/evict, optional original download, AI upscaler hook, **smart offline** picks |
| **Control** | Panel plasmoid (per-monitor picker), Meta+Ctrl+Alt shortcuts, KRunner, D-Bus / CLI, multi-monitor sync groups + search profiles, one wallpaper spanned across all screens |
| **Extras** | Essentials / All settings UI, curated/community presets, HTTPS preset import, Variety bridge, lock-screen image sync, KWallet API key, secret-scrubbing exports, UI in German, French, Spanish, Italian, Brazilian Portuguese, Dutch and Polish |

Almost everything beyond basic search is **opt-in** and off by default.

---

## Install

### KDE Store (recommended for most users)

1. Open [opendesktop.org/p/2368647](https://www.opendesktop.org/p/2368647/) or Discover → search **Wallhaven**.
2. Install the wallpaper package (and the **Wallhaven Control** plasmoid if offered separately).
3. System Settings → Appearance → Wallpaper → **Wallhaven**.
4. Optional: the panel widget, KRunner, shortcuts, KWallet, lock-screen sync, local folders and spanning need the helper that ships with the wallpaper. The settings dialog shows this command when it is not running (no sudo; add `--uninstall` to remove it):

   ```bash
   bash ~/.local/share/plasma/wallpapers/org.robertsm.wallhaven/tools/install-helper.sh
   ```

   Run it again after updating the wallpaper so the helper is updated too.

### From this repository (developers / latest main)

```bash
git clone https://github.com/doodersrage/wallhaven-plasma-6-plugin.git
cd wallhaven-plasma-6-plugin
./dev-helper.sh deploy
```

That validates, installs under `~/.local`, enables the user D-Bus service, registers KRunner, and restarts plasmashell.

### Packaging

| Distro | Notes |
|--------|--------|
| **Arch** | `packaging/PKGBUILD` (git) or `packaging/PKGBUILD.release` (tarball). AUR automation is ready when AUR signup is available again — see [packaging/README.md](packaging/README.md). |
| **Fedora / RPM** | `packaging/wallhaven-plasma.spec` |
| **Flatpak** | Manifest + notes in [docs/FLATHUB.md](docs/FLATHUB.md) |

After a system package install, enable the helper if needed:

```bash
systemctl --user enable --now wallhaven-dbus.service
```

---

## Quick start

1. **Wallpaper** — System Settings → Appearance → Wallpaper → **Wallhaven**. Enter a search (e.g. `nature`, `landscape`) or pick a browse mode.
2. **API key (optional)** — Required for NSFW and favorites. Prefer KWallet: paste the key, then **Save current API key to KWallet**. Details: [docs/KWALLET.md](docs/KWALLET.md).
3. **Panel control** — Add **Wallhaven Control** to a panel for next/prev, pause, history, like/dislike, and wallpaper info.
4. **KRunner** — System Settings → Search → Plasma Search → enable **Wallhaven**. Try `wh next` or `wallhaven search anime`.
5. **Shortcuts (optional)** — Arch: `sudo pacman -S extra-cmake-modules` then `./dev-helper.sh install-shortcuts` (Meta+Ctrl+Alt arrows / P / R).

First-run setup wizard in settings checks D-Bus, upscaler, and shortcuts status.

---

## Control without opening settings

| Surface | Examples |
|---------|----------|
| **Plasmoid** | Thumbnail swipe like/dislike, history scrubber, details popup, menu actions |
| **Desktop** | Right-click → Wallpaper Actions (next, similar, info, block, save…) |
| **CLI** | `./tools/wallhaven-ctl.sh next` · `search nature` · `info` · `importpreset https://…/preset.json` |
| **D-Bus** | `org.robertsm.Wallhaven` — see [docs/CONTROL.md](docs/CONTROL.md) |
| **KRunner** | `wh next`, `wallhaven search …`, open / block / copy tags |

Full guide: [docs/CONTROL.md](docs/CONTROL.md).

---

## Requirements

- **KDE Plasma 6.2 or newer** (the D-Bus QML API the plugin relies on arrived in 6.2; from 6.4 it uses signals instead of polling)
- Network access to `wallhaven.cc` (unless using offline playlist / cached-only modes)
- Optional: `realesrgan-ncnn-vulkan` on `PATH` for the upscaler hook
- Optional: `kwallet-query` for API key storage
- Optional: Extra CMake Modules to build global shortcuts

---

## Documentation

| Doc | Topic |
|-----|--------|
| [docs/CONTROL.md](docs/CONTROL.md) | Plasmoid, shortcuts, KRunner, D-Bus, CLI |
| [docs/KWALLET.md](docs/KWALLET.md) | API key + KWallet |
| [docs/SMOKE.md](docs/SMOKE.md) | Manual smoke checklist before releases |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Engine / config wiring rules |
| [docs/KDE_STORE.md](docs/KDE_STORE.md) | Store listing updates & screenshots |
| [docs/FLATHUB.md](docs/FLATHUB.md) | Flatpak / Flathub notes |
| [CHANGELOG.md](CHANGELOG.md) | Full release history |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Translations and contributions |
| [packaging/README.md](packaging/README.md) | Downstream packaging |

---

## What's new in 3.9.2
- Fixed: **Variety watch** turned off day/night and weekday/weekend searches (since 3.9.1) and weighted searches (since 3.8.0) whenever the helper started. **Update the helper too**; if your schedule was turned off, choose it again under *Search type*
- **Time capsules last one day**: they work with any search type and browse mode, leave your settings alone, and your usual search is back the next day. Starting a search yourself ends one for that day

## What's new in 3.9.1
- **Searches you start are always used**: panel, KRunner, command line and saved searches, and *Similar wallpapers*, switch to **One search** instead of being ignored while another search type is on. Your other searches are kept, and Undo brings the previous type back
- Presets set the search type too, unless they only change filters
- Fixed: the wallpaper could change again by itself shortly after "next"; Undo, presets, share links and sync profiles left out weighted searches; and **Apply** could undo part of a preset

## What's new in 3.9.0
- **Simpler settings**: options that have no effect are hidden, one **Search type** menu replaces three checkboxes, and specialist options are in a folded **Advanced** section. Your settings are kept
- **Settings search** finds options by the names, descriptions and menu choices on screen, in your language, and shows how many each tab has
- Fixed: a weighted search without results could stop new wallpapers; some options could not be turned off while greyed out, and text typed in the settings search was saved

## What's new in 3.8.0
- **Visual search** in the panel widget: browse thumbnails and pick one wallpaper
- **Weighted searches** (e.g. 70% landscape, 30% space), **learning from likes**, and **one wallpaper spanned across all screens** (all off by default)
- **KDE Store installs**: the settings show one command that sets up the helper (no sudo). Run it again after updating
- Fixed: cached wallpapers lost at login, KRunner not finding the plugin, and the settings page sliding in from the right when a text field was clicked

## What's new in 3.7.1
- **Motion effects on the Essentials page**: Ken Burns (slow pan/zoom) and parallax can be seen and switched off without opening All settings
- Installing from the KDE Store? Pick the newest file in *Get New Wallpaper Plugins*; older builds lack the fixes for a blank desktop after login

## What's new in 3.7.0
- **API key privacy**: with KWallet, the key is read straight from the wallet and kept in memory. It is no longer copied into the wallpaper settings file, a temp file, or a process command line (older copies are removed on upgrade)
- **Settings apply immediately**: changing the search, filters or interval in the settings dialog now takes effect at once instead of at the next manual reload
- **Much less background work**: the wallpaper and panel widget react to D-Bus signals instead of polling several times a second; the cache-size check no longer starts a process per cached file
- **Hardened helper**: `wallhaven-dbus.py` no longer accepts shell scripts at all, and slow downloads no longer freeze it
- Lock-screen repair leaves a lock wallpaper you picked yourself alone

Older releases: see [CHANGELOG.md](CHANGELOG.md).

---

## Development commands

```bash
./dev-helper.sh deploy              # install + D-Bus + KRunner + restart plasmashell
./dev-helper.sh check               # structure, wiring audit, unit tests, smoke
./dev-helper.sh release             # tag + GitHub release from metadata version
./dev-helper.sh install-shortcuts   # Meta+Ctrl+Alt global shortcuts
./dev-helper.sh register-preset     # wallhaven://preset/ URL handler

./tools/wallhaven-ctl.sh next
./tools/wallhaven-ctl.sh search nature
./tools/wallhaven-ctl.sh info

./scripts/sync-i18n.sh              # extract strings, refresh .po, compile .mo
./scripts/capture-screenshots.sh --list
./tools/variety-bridge.sh --apply
```

Custom shortcut / D-Bus examples: `examples/plasma-shortcuts.md`.

---

## License

GPL-2.0-or-later
