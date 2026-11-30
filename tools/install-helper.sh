#!/usr/bin/env bash
# Set up the Wallhaven helper (org.robertsm.Wallhaven) for the current user.
#
# The KDE Store installs only the wallpaper package. The helper ships inside it
# but nothing registers it. This script does, without sudo and without touching
# the wallpaper itself:
#
#   bash ~/.local/share/plasma/wallpapers/org.robertsm.wallhaven/tools/install-helper.sh
#
# usage: install-helper.sh [--uninstall]
set -euo pipefail

PKG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
DATA_DIR="${DATA_HOME}/wallhaven-plasma"
UNIT="${CONFIG_HOME}/systemd/user/wallhaven-dbus.service"
BUS_SERVICE="${DATA_HOME}/dbus-1/services/org.robertsm.Wallhaven.service"
KRUNNER="${DATA_HOME}/krunner/dbusplugins/org.robertsm.wallhaven.desktop"

if [[ "${1:-}" == "--uninstall" ]]; then
    systemctl --user disable --now wallhaven-dbus.service 2>/dev/null || true
    rm -f "${UNIT}" "${BUS_SERVICE}" "${KRUNNER}"
    systemctl --user daemon-reload
    echo "Wallhaven helper removed. The wallpaper keeps working without it."
    exit 0
elif [[ $# -gt 0 ]]; then
    echo "usage: $(basename "$0") [--uninstall]" >&2
    exit 2
fi

if [[ "${EUID}" -eq 0 ]]; then
    echo "Run this as your normal user, not with sudo." >&2
    exit 1
fi

# Check before writing anything, so a failure leaves no unit that cannot start.
if ! /usr/bin/python3 -c "import dbus, gi; from gi.repository import GLib" >/dev/null 2>&1; then
    cat >&2 <<'EOF'
The helper needs the python3 'dbus' and 'gi' modules. Install them, then run this again:
  Fedora:   sudo dnf install python3-dbus python3-gobject-base
  Arch:     sudo pacman -S python-dbus python-gobject
  Debian:   sudo apt install python3-dbus python3-gi
  openSUSE: sudo zypper install python3-dbus-python python3-gobject
EOF
    exit 1
fi

for f in tools/wallhaven-dbus.py tools/wallhaven-dbus.service.in share/org.robertsm.Wallhaven.service.in; do
    if [[ ! -f "${PKG_DIR}/${f}" ]]; then
        echo "Missing ${PKG_DIR}/${f}; reinstall the wallpaper from the KDE Store." >&2
        exit 1
    fi
done

# Copy it out of the package: a Store update replaces that directory.
mkdir -p "${DATA_DIR}/tools" "$(dirname "${UNIT}")" "$(dirname "${BUS_SERVICE}")"
for f in wallhaven-dbus.py wallhaven-ctl.sh; do
    if [[ -f "${PKG_DIR}/tools/${f}" && ! "${PKG_DIR}/tools/${f}" -ef "${DATA_DIR}/tools/${f}" ]]; then
        install -m755 "${PKG_DIR}/tools/${f}" "${DATA_DIR}/tools/${f}"
    fi
done
sed "s|@INSTALL_DIR@|${DATA_DIR}|g" "${PKG_DIR}/tools/wallhaven-dbus.service.in" > "${UNIT}"
sed "s|@INSTALL_DIR@|${DATA_DIR}|g" "${PKG_DIR}/share/org.robertsm.Wallhaven.service.in" > "${BUS_SERVICE}"

if [[ -f "${PKG_DIR}/krunner/org.robertsm.wallhaven.desktop" ]]; then
    install -Dm644 "${PKG_DIR}/krunner/org.robertsm.wallhaven.desktop" "${KRUNNER}"
fi

systemctl --user daemon-reload
systemctl --user reset-failed wallhaven-dbus.service >/dev/null 2>&1 || true
systemctl --user enable wallhaven-dbus.service
# Restart, not just start: an updated script must replace the running one.
systemctl --user restart wallhaven-dbus.service
sleep 1
if ! systemctl --user is-active --quiet wallhaven-dbus.service; then
    echo "The helper did not start. Recent log:" >&2
    journalctl --user -u wallhaven-dbus.service -n 20 --no-pager >&2 || true
    exit 1
fi
echo "Wallhaven helper is running. The wallpaper settings show it as online within a few seconds."
