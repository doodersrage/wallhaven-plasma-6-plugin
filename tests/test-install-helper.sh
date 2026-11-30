#!/usr/bin/env bash
# install-helper.sh from a KDE Store-like package dir. Throwaway HOME and a fake
# systemctl: never touches the real user services.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if ! /usr/bin/python3 -c "import dbus, gi" >/dev/null 2>&1; then
    echo "Skipping install-helper test (python3-dbus/python3-gi not installed)"
    exit 0
fi
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

PKG="${TMP}/home with space/.local/share/plasma/wallpapers/org.robertsm.wallhaven"
mkdir -p "${PKG}" "${TMP}/bin"
cp -r "${ROOT}/tools" "${ROOT}/share" "${ROOT}/krunner" "${PKG}/"
cat > "${TMP}/bin/systemctl" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "${TMP}/systemctl.log"
EOF
chmod +x "${TMP}/bin/systemctl"

run() {
    env -u XDG_DATA_HOME -u XDG_CONFIG_HOME HOME="${TMP}/home" PATH="${TMP}/bin:${PATH}" \
        bash "${PKG}/tools/install-helper.sh" "$@"
}
fail() { echo "FAIL: $*" >&2; exit 1; }

mkdir -p "${TMP}/home"
DATA="${TMP}/home/.local/share"
UNIT="${TMP}/home/.config/systemd/user/wallhaven-dbus.service"
run >/dev/null
run >/dev/null  # running it again (an update) must work
grep -qF "${DATA}/wallhaven-plasma/tools/wallhaven-dbus.py" "${UNIT}" || fail "unit points elsewhere"
! grep -q '@INSTALL_DIR@' "${UNIT}" || fail "unit template not filled in"
[[ -x "${DATA}/wallhaven-plasma/tools/wallhaven-dbus.py" ]] || fail "helper not copied out of the package"
[[ -f "${DATA}/dbus-1/services/org.robertsm.Wallhaven.service" ]] || fail "no D-Bus activation file"
[[ -f "${DATA}/krunner/dbusplugins/org.robertsm.wallhaven.desktop" ]] || fail "KRunner entry not where KRunner looks"
grep -q 'restart wallhaven-dbus.service' "${TMP}/systemctl.log" || fail "helper not restarted"

run --uninstall >/dev/null
[[ ! -e "${UNIT}" && ! -e "${DATA}/krunner/dbusplugins/org.robertsm.wallhaven.desktop" ]] || fail "uninstall left files"
if run --bogus >/dev/null 2>&1; then fail "unknown option accepted"; fi
echo "install-helper test passed"
