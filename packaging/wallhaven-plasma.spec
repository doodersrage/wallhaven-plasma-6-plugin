Name:           wallhaven-plasma
Version:        3.9.2
Release:        1%{?dist}
Summary:        Wallhaven wallpaper plugin for KDE Plasma 6
License:        GPL-2.0-or-later
URL:            https://github.com/doodersrage/wallhaven-plasma-6-plugin
Source0:        %{url}/releases/download/v%{version}/%{name}-%{version}.tar.xz
BuildArch:      noarch
Requires:       plasma-workspace >= 6.2
Requires:       python3-dbus
Requires:       python3-gobject

%description
Wallhaven.cc wallpapers for KDE Plasma 6 with slideshow, KRunner, D-Bus, and MPRIS control.

%prep
# The release tarball has no top-level directory.
%autosetup -c

%install
mkdir -p %{buildroot}%{_datadir}/plasma/wallpapers/org.robertsm.wallhaven
cp -r contents metadata.json %{buildroot}%{_datadir}/plasma/wallpapers/org.robertsm.wallhaven/
mkdir -p %{buildroot}%{_datadir}/plasma/plasmoids/org.robertsm.wallhaven.control
cp -r plasmoid/contents plasmoid/metadata.json %{buildroot}%{_datadir}/plasma/plasmoids/org.robertsm.wallhaven.control/
install -Dpm644 krunner/org.robertsm.wallhaven.desktop \
    %{buildroot}%{_datadir}/krunner/dbusplugins/org.robertsm.wallhaven.desktop
install -Dpm644 metainfo/org.robertsm.wallhaven.metainfo.xml \
    %{buildroot}%{_datadir}/metainfo/org.robertsm.wallhaven.metainfo.xml
install -Dpm644 contents/notifications/org.robertsm.wallhaven.notifyrc \
    %{buildroot}%{_datadir}/knotifications6/org.robertsm.wallhaven.notifyrc
mkdir -p %{buildroot}%{_datadir}/wallhaven-plasma/tools
cp -r tools/* %{buildroot}%{_datadir}/wallhaven-plasma/tools/
chmod +x %{buildroot}%{_datadir}/wallhaven-plasma/tools/*.sh \
    %{buildroot}%{_datadir}/wallhaven-plasma/tools/*.py 2>/dev/null || true
if compgen -G "contents/locale/*/LC_MESSAGES/*.mo" >/dev/null; then
    for mo in contents/locale/*/LC_MESSAGES/*.mo; do
        locale="$(echo "${mo}" | sed -n 's|.*/locale/\([^/]*\)/.*|\1|p')"
        install -Dpm644 "${mo}" \
            %{buildroot}%{_datadir}/locale/${locale}/LC_MESSAGES/org.robertsm.wallhaven.mo
    done
fi
install -Dpm644 packaging/wallhaven-dbus.service \
    %{buildroot}%{_prefix}/lib/systemd/user/wallhaven-dbus.service
install -Dpm644 share/org.robertsm.Wallhaven.service.in \
    %{buildroot}%{_datadir}/dbus-1/services/org.robertsm.Wallhaven.service
sed -i 's|@INSTALL_DIR@|%{_datadir}/wallhaven-plasma|g' \
    %{buildroot}%{_datadir}/dbus-1/services/org.robertsm.Wallhaven.service
install -Dpm644 share/wallhaven-preset.desktop.in \
    %{buildroot}%{_datadir}/applications/wallhaven-preset.desktop
sed -i 's|/home/USER/.local/share/wallhaven-plasma/tools|%{_datadir}/wallhaven-plasma/tools|g' \
    %{buildroot}%{_datadir}/applications/wallhaven-preset.desktop

%files
%{_datadir}/plasma/wallpapers/org.robertsm.wallhaven/
%{_datadir}/plasma/plasmoids/org.robertsm.wallhaven.control/
%{_datadir}/krunner/dbusplugins/org.robertsm.wallhaven.desktop
%{_datadir}/metainfo/org.robertsm.wallhaven.metainfo.xml
%{_datadir}/knotifications6/org.robertsm.wallhaven.notifyrc
%{_datadir}/wallhaven-plasma/tools/
%{_prefix}/lib/systemd/user/wallhaven-dbus.service
%{_datadir}/dbus-1/services/org.robertsm.Wallhaven.service
%{_datadir}/locale/*/LC_MESSAGES/org.robertsm.wallhaven.mo
%{_datadir}/applications/wallhaven-preset.desktop

%changelog
* Mon Nov 30 2026 Wallhaven Plasma Port <wallhaven@local> - 3.9.2-1
- Variety watch no longer turns off schedules and weighted searches
- Time capsules last one day and leave the settings alone

* Mon Nov 30 2026 Wallhaven Plasma Port <wallhaven@local> - 3.9.1-1
- Searches the user starts are used even when another search type is on
- Presets set the search type; Undo, presets and sync profiles keep weighted searches

* Mon Nov 30 2026 Wallhaven Plasma Port <wallhaven@local> - 3.9.0-1
- Shorter settings: unused options hidden, one search type menu, Advanced section
- Settings search covers every option, in the user's language

* Mon Nov 30 2026 Wallhaven Plasma Port <wallhaven@local> - 3.8.0-1
- Visual search, weighted searches, learning from likes, spanned wallpapers
- Keep the wallpaper cache across logins; KRunner entry where KRunner looks
- Make the package buildable: Source0, setup without a top-level directory

* Fri Oct 16 2026 Wallhaven Plasma Port <wallhaven@local> - 3.7.1-1
- Ken Burns and parallax shown on the Essentials settings page; engine split
  out of main.qml; tests for installs without the D-Bus helper
* Thu Oct 01 2026 Wallhaven Plasma Port <wallhaven@local> - 3.7.0-1
- Keep the KWallet API key out of the config file; D-Bus signals instead of polling;
  settings changes apply immediately; no shell in the D-Bus helper
* Sun Sep 27 2026 Wallhaven Plasma Port <wallhaven@local> - 3.6.0-1
- Reorganize wallpaper settings: Essentials page plus six task-based tabs
* Sun Sep 27 2026 Wallhaven Plasma Port <wallhaven@local> - 3.5.6-1
- Fix Control plasmoid, global shortcuts, KRunner, KWallet, CLI routing; move shortcuts to Meta+Ctrl+Alt
* Fri Sep 11 2026 Wallhaven Plasma Port <wallhaven@local> - 3.5.5-1
- Fix lock screen sync blocked by D-Bus allowlist; restart dbus on deploy
* Tue Sep 08 2026 Wallhaven Plasma Port <wallhaven@local> - 3.5.3-1
- Blank-monitor and multi-monitor reliability hardening
* Sun Sep 06 2026 Wallhaven Plasma Port <wallhaven@local> - 3.5.1-1
- Reliability: rate-limit storms, lock-screen sync, wake/load wallpaper restore
* Sun Sep 06 2026 Wallhaven Plasma Port <wallhaven@local> - 3.5.0-1
- Multi-monitor trust UI, trip warm cancel/progress, i18n locales, control-bus regression tests

* Fri Sep 04 2026 Wallhaven Plasma Port <wallhaven@local> - 3.4.1-1
- Fix notification flood and multi-monitor search overwrite
* Fri Sep 04 2026 Wallhaven Plasma Port <wallhaven@local> - 3.4.0-1
- Daily-driver: auth UX, cache warm/prune, trip mode, plasmoid controls
* Thu Sep 03 2026 Wallhaven Plasma Port <wallhaven@local> - 3.3.1-1
- Fix API key D-Bus PendingReply corruption (401s)

* Thu Sep 03 2026 Wallhaven Plasma Port <wallhaven@local> - 3.3.0-1
- 3.3.0 release

* Wed Sep 02 2026 Wallhaven Plasma Port <wallhaven@local> - 3.2.0-1
- 3.2.0 release

* Mon Aug 31 2026 Wallhaven Plasma Port <wallhaven@local> - 3.1.0-1
- 3.1.0 release

* Fri Aug 28 2026 Wallhaven Plasma Port <wallhaven@local> - 3.0.1-1
- 3.0.1 hotfix

* Fri Aug 28 2026 Wallhaven Plasma Port <wallhaven@local> - 3.0.0-1
- 3.0.0 release

* Thu Aug 27 2026 Wallhaven Plasma Port <wallhaven@local> - 2.9.1-1
- Fix blank wallpaper settings from duplicate QML visible property

* Thu Aug 27 2026 Wallhaven Plasma Port <wallhaven@local> - 2.9.0-1
- Offline playlist, settings filter, details sheet, API health, KWallet save

* Wed Aug 26 2026 Wallhaven Plasma Port <wallhaven@local> - 2.8.0-1
- Wiring audit, smoke CI, collections by user, HTTP presets, laptop mode, wallpaper info

* Tue Aug 25 2026 Wallhaven Plasma Port <wallhaven@local> - 2.7.0-1
- Hardening, preset browser, similar browse mode, idle pause, sync profiles, plasmoid polish

* Sun Aug 23 2026 Wallhaven Plasma Port <wallhaven@local> - 2.6.2-1
- Wire prefer-sharper, weather search, music/lock D-Bus unwrap, settings cfg bindings

* Fri Aug 21 2026 Wallhaven Plasma Port <wallhaven@local> - 2.6.1-1
- D-Bus name ownership, rolling disk cache, settings upscaler/history fixes

* Fri Aug 14 2026 Wallhaven Plasma Port <wallhaven@local> - 2.0.0-1
- Stable 2.0 milestone: Variety preview, Flatpak, AppStream screenshots, stable PKGBUILD

* Fri Aug 14 2026 Wallhaven Plasma Port <wallhaven@local> - 1.8.0-1
- Attribution layout, settings import via D-Bus, debug log append, slideshow auto-resume, packaging locales/systemd

* Fri Aug 14 2026 Wallhaven Plasma Port <wallhaven@local> - 1.7.1-1
- Plasmashell stability: D-Bus ReadTextFile, inline settings wizard, cache URL fix

* Fri Aug 14 2026 Wallhaven Plasma Port <wallhaven@local> - 1.7.0-1
- Complete packaging with tools, metainfo, notifications, preset URL handler

* Fri Aug 14 2026 Wallhaven Plasma Port <wallhaven@local> - 1.6.0-1
- Initial RPM packaging stub
