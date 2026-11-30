# KDE Store submission

Wallhaven is published on OpenDesktop / KDE Store:

**https://www.opendesktop.org/p/2368647/**

## Updating the listing

When you ship a new release (current: **3.9.2**):

1. Build/publish: `./dev-helper.sh release` → GitHub Release + `wallhaven-plasma-X.Y.Z.tar.xz`
2. Upload the new file on the product **Files** tab at [opendesktop.org/p/2368647](https://www.opendesktop.org/p/2368647/), and **archive the previous files** there: Plasma's *Get New Wallpaper Plugins* offers every active file in a picker, so old builds stay installable otherwise
3. Paste release notes from `CHANGELOG.md` (the new version's section) into the store description / changelog field
4. Replace screenshots if the UI changed (`./scripts/capture-screenshots.sh`)
5. Confirm AppStream in git matches (`metainfo/org.robertsm.wallhaven.metainfo.xml` release entry)

### 3.9.2 store blurb (copy/paste)

```
v3.9.2 — Important if you use Variety watch: it no longer turns off day/night,
weekday/weekend or weighted searches. Run the helper's setup command again
after updating, then choose your search type again if it was turned off.
Time capsules now last one day and leave your settings alone. Please install
the newest file only.
```

### 3.9.1 store blurb (copy/paste)

```
v3.9.1 — Searches you start yourself are now used even when day/night,
weekday/weekend or weighted searches are on. Presets set the search type,
Apply no longer undoes part of a preset, and Undo, presets and sync profiles
keep weighted searches. If you use the optional helper, run its setup command
again after updating. Please install the newest file only.
```

### 3.9.0 store blurb (copy/paste)

```
v3.9.0 — Simpler settings: options that have no effect are hidden, one menu
chooses the search type, and specialist options are in an Advanced section.
The settings search now works in your language and covers names, descriptions
and menu choices. Your settings are kept. If you use the optional helper, run
its setup command again after updating. Please install the newest file only.
```

### 3.8.0 store blurb (copy/paste)

```
v3.8.0 — New: visual search in the panel widget, weighted searches, learning
from likes, and one wallpaper spanned across all screens. Fixed: cached
wallpapers lost at login, KRunner, and the settings page sliding sideways when
you click a text field. The settings now show one command to set up the
optional helper; run it again after each update. Please install the newest
file only.
```

### 3.7.1 store blurb (copy/paste)

```
v3.7.1 — Ken Burns and parallax are shown on the Essentials settings page, so a
zooming wallpaper is easy to switch off. Please install the newest file only.
```

### 3.5.1 store blurb (copy/paste)

```
v3.5.1 — Reliability: stop rate-limit wallpaper storms, less portrait repeats,
lock-screen sync that reloads, restore wallpaper after sleep/login.
```

### 3.5.0 store blurb (copy/paste)

```
v3.5.0 — Multi-monitor search trust (copy search to other screens), trip warm
progress/cancel with cache fill %, and new pt-BR/nl/pl translations.
```

### 3.4.1 store blurb (copy/paste)

```
v3.4.1 — Hotfix: stop notification floods from retries/filters; isolate
per-screen sync groups so search no longer overwrites every monitor.
```

### 3.4.0 store blurb (copy/paste)

```
v3.4.0 — API auth UX, cache warm/prune/quota, trip mode, plasmoid search
history and purity toggles, notification actions, and settings undo.
```

### 3.3.1 store blurb (copy/paste)

```
v3.3.1 — Hotfix: stop saving stringified D-Bus replies as the Wallhaven API
key (which caused persistent 401 errors). Bad keys are scrubbed on startup.
```

### 3.3.0 store blurb (copy/paste)

```
v3.3.0 — Offline tag filter and cache browser re-tag, multi-monitor plasmoid
controls, desktop/offline one-click profiles, searchable preset gallery, and
more DE/FR/ES/IT translations.
```

### 3.2.0 store blurb (copy/paste)

```
v3.2.0 — Cache tags for smarter day/night offline picks, named local folder
playlists, plasmoid wallpaper-settings shortcut and status tips, plus more
DE/FR/ES/IT translations.
```

### 3.1.0 store blurb (copy/paste)

```
v3.1.0 — Compact plasmoid with search and cache pin, local-folder depth/exclude/sort,
day-aware smart offline, preset gallery tiles, and lock-screen sync status.
```

### 3.0.0 store blurb (copy/paste)

```
v3.0.0 — Simple/Advanced settings, local folder browse mode, smart offline cache
picks, reduced-motion accessibility, secret-scrubbing exports, typed D-Bus status
helpers, and per-monitor plasmoid control.
```

### 2.9.0 store blurb (copy/paste)

```
v2.9.0 — Settings filter that hides rows, offline playlist browse mode, collection URL
parse + name filter, wallpaper details sheet, API health/rate-limit visibility, and
KWallet save for API keys.
```

### 2.8.0 store blurb (copy/paste)

```
v2.8.0 — Collections by username, HTTPS preset import, laptop power-saving preset,
wallpaper info action, longer seen-history with clear, per-screen sync-group helper,
bug-report JSON export, and stricter settings wiring CI.
```


## Prerequisites for each release

1. Release tarball from GitHub Releases or `./dev-helper.sh release`
2. Six screenshots at **1280×720** (or wider) in `screenshots/`
3. AppStream file: `metainfo/org.robertsm.wallhaven.metainfo.xml`

## Capture real screenshots

```bash
./dev-helper.sh deploy
# Configure Wallhaven wallpaper + add Wallhaven Control plasmoid to panel
./scripts/capture-screenshots.sh --list
./scripts/capture-screenshots.sh
```

Required files:

| File | Content |
|------|---------|
| `settings-source.png` | Settings → Source tab with preview |
| `settings-filters.png` | Filters tab + tag blocklist |
| `settings-advanced.png` | Advanced tab + history gallery |
| `plasmoid-control.png` | Panel plasmoid with thumb + countdown |
| `desktop-wallpaper.png` | Desktop with wallpaper (+ optional attribution) |
| `wallpaper-actions.png` | Right-click → Wallpaper Actions menu |

Placeholder crops (when UI capture is unavailable):

```bash
./scripts/generate-screenshots-from-preview.sh
```

Commit updated PNGs and push before tagging a release.

## First-time submission (done)

Listing created at [opendesktop.org/p/2368647](https://www.opendesktop.org/p/2368647/).

Publisher portal: [store.kde.org/publish](https://store.kde.org/publish/)

Set license **GPL-2.0-or-later**, category **Utilities**. Metadata reference: `metainfo/org.robertsm.wallhaven.metainfo.xml`.

## Discover (Flatpak)

Flatpak manifest: `flatpak/org.robertsm.wallhaven.yaml`

Build locally (Neon recommended):

```bash
flatpak-builder --force-clean --repo=repo flatpak-build flatpak/org.robertsm.wallhaven.yaml
```

## AUR automation

Add repository secret `AUR_SSH_PRIVATE_KEY` to enable automatic AUR publish on release tags (`.github/workflows/aur-publish.yml`).

Manual:

```bash
cd packaging
makepkg -si   # -git PKGBUILD
```

Stable tarball PKGBUILD: `packaging/PKGBUILD.release`
