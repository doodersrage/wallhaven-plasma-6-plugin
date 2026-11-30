# Manual smoke checklist

Run after `./dev-helper.sh deploy` and before tagging a release.

## 3.9.2 — things only a person can check

- [ ] With **Day and night** on, add a time capsule for today (`MM-DD|search|label`) and Apply: its wallpapers and one notification per screen appear, the settings name the capsule, and Search type is still **Day and night**
- [ ] Search from the panel: that search is used, also after logging out and in; Undo brings the capsule back
- [ ] Leave a capsule on over midnight (also with the computer asleep): the usual search is back within a minute or so
- [ ] With Variety watch and a schedule on, restart `wallhaven-dbus.service`: the schedule stays on

## 3.9.1 — things only a person can check

- [ ] Search type **Day and night**, then search from the panel: that search is used and the settings show **One search**; Undo in the panel brings Day and night back
- [ ] In the settings, apply a preset while **Weekdays and weekends** is on, click Apply, reopen: the preset's search is still used

## 3.9 — things only a person can check

- [ ] All settings: type in the search box: results on every tab, counts in the tab titles, focus stays in the box; clear it: everything is back on **every** tab
- [ ] Typing in the search box alone does not enable **Apply**
- [ ] **Search type**: pick each entry, Apply, reopen: the same entry and its fields are shown
- [ ] Maintenance → **Show advanced options**: change a network timeout, Apply, reopen: the value is kept
- [ ] Turn Ken Burns on and off: its options appear and disappear without the page jumping

## 3.8 — things only a person can check

- [ ] Reboot: the last wallpaper is back on **every** screen, also with the network unplugged (issue #1; ideally on Fedora with a KDE Store install)
- [ ] KDE Store-style install without the helper: settings show the setup command; *Copy command* works on Wayland; running it clears the message
- [ ] KRunner lists Wallhaven after a deploy and re-login (`wh next`)
- [ ] Panel widget: grid button opens thumbnails, *More* adds some, a click shows that wallpaper
- [ ] Span screens on for all screens: the image lines up across the edges, also with different scale factors; *Next* on either screen changes both
- [ ] Turn Span screens off on one screen: within about 2.5 minutes the other is a normal wallpaper again
- [ ] Open every settings tab, change something in each, Apply, reopen: all values are kept

## 3.7 — things only a person can check

- [ ] Change the search text in settings and click **Apply**: the wallpaper refetches once, without pressing Reload
- [ ] Change the interval and Apply: the widget countdown restarts with the new interval
- [ ] Paste the API key → **Save current API key to KWallet**: the field empties, the hint shows the key's last four characters, and `grep -c '^ApiKey=.\+' ~/.config/plasma-org.kde.plasma.desktop-appletsrc` prints `0`
- [ ] Log out and in: NSFW/favorites still work (key came from the wallet) and that `grep` still prints `0`
- [ ] Lock and unlock the screen: wallpaper is on screen again within a couple of seconds on every monitor
- [ ] With lock-screen sync on, the lock screen shows the current wallpaper; with it off everywhere and your own lock wallpaper set, that wallpaper stays
- [ ] Add **Wallhaven Control** to a panel: next / pause react immediately and the thumbnail follows the wallpaper
- [ ] Unplug a monitor: after 5 minutes it is gone from the widget's monitor picker

## D-Bus and control

- [ ] `systemctl --user is-active wallhaven-dbus.service` → `active`
- [ ] `qdbus6 org.robertsm.Wallhaven /Wallhaven org.robertsm.Wallhaven.Ping` → `ok`
- [ ] Wallpaper settings: D-Bus warning banner at the top clears within ~5s
- [ ] `./tools/wallhaven-ctl.sh next` advances wallpaper

## Search and filters

- [ ] **Prefer sharper matches** (Search → Filters): with random sort, undersized images appear less often over ~10 advances
- [ ] **Weather-reactive** (Effects): set a city, enable toggle; journal/debug shows weather tag appended to search
- [ ] **Tag favorites / blocklist**: edit, Apply, next fetch respects tags
- [ ] **More like current** browse mode: slideshow stays on `like:<id>` variants

## Cache and offline

- [ ] Disk cache count increases after new wallpapers
- [ ] Settings → cache list auto-updates without manual Refresh
- [ ] **Cache original file** (when enabled): cached JPG matches full resolution from Wallhaven
- [ ] **Offline only** with empty cache shows a desktop notification

## Effects

- [ ] Ken Burns + **Music-reactive**: Ken Burns speeds up while Spotify/VLC is playing
- [ ] **Screen lock pause**: slideshow pauses on lock, resumes on unlock
- [ ] **Pause on idle** (if enabled): pauses after session idle threshold

## Settings UI

- [ ] Essentials page: changing Search / categories / interval / pause / lock screen there matches All settings after switching
- [ ] Opening settings and switching Essentials ↔ All settings without edits leaves Apply disabled
- [ ] Tag blocklist, favorites, rotation list, time capsules, presets survive close/reopen
- [ ] Settings filter text persists after Apply/reopen
- [ ] Setup wizard shows D-Bus/upscaler status

## Plasmoid

- [ ] Thumbnail + tags line visible when D-Bus online
- [ ] History popup lists recent wallpapers; click restores one
- [ ] Swipe like/dislike updates tag favorites/blocklist
- [ ] Menu → Wallpaper info shows details / notification

## Sync groups

- [ ] Save profile for sync group A, switch group B, switch back — search settings restore
- [ ] “Use this screen’s name as sync group” sets group to cache namespace

## 2.9 extras

- [ ] Browse mode **Offline playlist** cycles cache; pinned-only skips unpinned
- [ ] Collection URL parse + filter-by-name on loaded collections
- [ ] Wallpaper Info opens details sheet; plasmoid menu shows details popup
- [ ] Diagnostics shows API health / rate-limit count
- [ ] Save API key to KWallet; restart still loads it with the toggle on
- [ ] Settings filter hides unrelated Form rows (try “playlist”, “kwallet”, “health”)
