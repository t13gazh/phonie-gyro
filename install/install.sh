#!/usr/bin/env bash
set -Eeuo pipefail

# ───────────────────────────
# Config (Repo/Branch/Locale)
# ───────────────────────────
REPO_USER="t13gazh"
REPO_NAME="phonie-gyro"
REPO_REF="main"
RAW_BASE="https://raw.githubusercontent.com/${REPO_USER}/${REPO_NAME}/${REPO_REF}"

# Sprache: auto via $LANG, override via --lang de|en
LANG_CHOICE=""
[[ "${LANG:-}" =~ ^de ]] && LANG_CHOICE="de"
[[ -z "${LANG_CHOICE}" ]] && LANG_CHOICE="en"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --lang) LANG_CHOICE="${2:-en}"; shift 2;;
    --user) OVERRIDE_USER="${2:-}"; shift 2;;
    --no-start) NO_START=1; shift;;
    *) echo "Unknown option: $1"; exit 1;;
  esac
done

# ───────────────────────────
# i18n helpers
# ───────────────────────────
msg() {
  local key="$1"
  case "${LANG_CHOICE}" in
    de)
      case "$key" in
        need_root)             echo "Bitte mit sudo/root ausführen."; ;;
        checking_prereq)       echo "==> Prüfe Voraussetzungen"; ;;
        installing_deps)       echo "==> apt update & benötigte Pakete installieren"; ;;
        enabling_i2c)          echo "==> I²C aktivieren (idempotent)"; ;;
        choosing_user)         echo "==> Service-Benutzer ermitteln/auswählen"; ;;
        downloading)           echo "==> Dateien laden & installieren"; ;;
        systemd_ops)           echo "==> systemd: reload, enable, start"; ;;
        finished)              echo "==> Fertig"; ;;
        maybe_reboot)          echo "Hinweis: Falls I²C eben erst aktiviert wurde, ist ggf. ein Reboot nötig."; ;;
        user_line)             echo "Service-Benutzer: "; ;;
        setup_helper)          echo "Setup-Assistent:  sudo phonie-gyro-setup"; ;;
        live_logs)             echo "Logs (live):      journalctl -u phonie-gyro -f"; ;;
        summary_title)         echo "Dieser Installer wird folgende Änderungen vornehmen:"; ;;
        summary_list)          cat <<'EOF'
 • I²C unterstützen/aktivieren:
   - /boot/config.txt: 'dtparam=i2c_arm=on' (falls noch nicht vorhanden)
   - Kernelmodul i2c-dev (via /etc/modules, falls nötig)
   - Paketabhängigkeiten: python3, python3-smbus, i2c-tools, mpc
   - Benutzer wird zur Gruppe 'i2c' hinzugefügt
 • Dateien installieren:
   - /usr/local/bin/phonie-gyro.py (Daemon)
   - /usr/local/bin/phonie-gyro-setup (Einrichtungsassistent)
   - /etc/phonie-gyro.conf (wird NUR erstellt, falls nicht vorhanden)
   - /etc/systemd/system/phonie-gyro.service (systemd-Unit)
 • Dienstverwaltung:
   - systemctl daemon-reload
   - Dienst aktivieren (enable) und starten (start) – optional
 • Annahmen zur Pinbelegung (für Info, nicht geändert):
   - MPU-6050: I²C SDA=GPIO2 (Pin 3), SCL=GPIO3 (Pin 5), 3V3+GND
   - RC522 (typisch): SPI0 CE0=GPIO8 (Pin 24), SCLK=GPIO11 (23),
     MOSI=GPIO10 (19), MISO=GPIO9 (21), RST=Bsp. GPIO25 (22)
   - HiFiBerry MiniAmp: nutzt I²S (GPIO 18–21); wird nicht verändert
 • Mögliche Wechselwirkungen (nur Hinweis):
   - OnOff SHIM (typisch BCM17/4) o. andere HATs könnten Pins belegen
   - Wir ändern KEINE SPI/I²S-Overlays und KEINE fremden Dienste
EOF
          ;;
        confirm_install)       echo -n "Fortfahren und installieren? [j/N]: "; ;;
        aborting)              echo "Abbruch."; ;;
        select_user_prompt)    echo "Wähle den Benutzer, unter dem der Dienst laufen soll:"; ;;
        enter_user)            echo -n "Oder benutzerdefinierten Namen eingeben (leer für Abbruch): "; ;;
        invalid_user)          echo "Ungültiger Benutzer."; ;;
        none_users)            echo "Keine passenden Benutzer gefunden (UID>=1000). Bitte mit --user angeben."; ;;
      esac;;
    *)
      case "$key" in
        need_root)             echo "Please run as root (sudo)."; ;;
        checking_prereq)       echo "==> Checking prerequisites"; ;;
        installing_deps)       echo "==> apt update & installing required packages"; ;;
        enabling_i2c)          echo "==> Enabling I²C (idempotent)"; ;;
        choosing_user)         echo "==> Detecting/selecting service user"; ;;
        downloading)           echo "==> Downloading & installing files"; ;;
        systemd_ops)           echo "==> systemd: reload, enable, start"; ;;
        finished)              echo "==> Done"; ;;
        maybe_reboot)          echo "Note: If I²C was just enabled, a reboot may be required."; ;;
        user_line)             echo "Service user: "; ;;
        setup_helper)          echo "Setup helper:   sudo phonie-gyro-setup"; ;;
        live_logs)             echo "Live logs:      journalctl -u phonie-gyro -f"; ;;
        summary_title)         echo "This installer will make the following changes:"; ;;
        summary_list)          cat <<'EOF'
 • Enable/ensure I²C support:
   - /boot/config.txt: 'dtparam=i2c_arm=on' (if missing)
   - Kernel module i2c-dev (via /etc/modules if needed)
   - Packages: python3, python3-smbus, i2c-tools, mpc
   - Add chosen user to 'i2c' group
 • Install files:
   - /usr/local/bin/phonie-gyro.py (daemon)
   - /usr/local/bin/phonie-gyro-setup (setup assistant)
   - /etc/phonie-gyro.conf (created ONLY if absent)
   - /etc/systemd/system/phonie-gyro.service (systemd unit)
 • Manage service:
   - systemctl daemon-reload
   - enable and start the service – optional
 • Pinout assumptions (informational; NOT changed):
   - MPU-6050: I²C SDA=GPIO2 (pin 3), SCL=GPIO3 (pin 5), 3V3+GND
   - RC522 (typical): SPI0 CE0=GPIO8 (pin 24), SCLK=GPIO11 (23),
     MOSI=GPIO10 (19), MISO=GPIO9 (21), RST=e.g. GPIO25 (22)
   - HiFiBerry MiniAmp uses I²S (GPIO 18–21); not touched here
 • Possible interactions (heads-up):
   - OnOff SHIM (typical BCM17/4) or other HATs may use GPIOs
   - We do NOT change SPI/I²S overlays or external services
EOF
          ;;
        confirm_install)       echo -n "Proceed with installation? [y/N]: "; ;;
        aborting)              echo "Aborting."; ;;
        select_user_prompt)    echo "Select the user the service should run as:"; ;;
        enter_user)            echo -n "Or enter a custom user (blank to abort): "; ;;
        invalid_user)          echo "Invalid user."; ;;
        none_users)            echo "No suitable users found (UID>=1000). Please pass --user."; ;;
      esac;;
  esac
}

need_cmd(){ command -v "$1" >/dev/null 2>&1; }

if [[ $EUID -ne 0 ]]; then
  msg need_root; exit 1
fi

# Show summary & confirm
echo
msg summary_title
msg summary_list
echo
read -r -p "$(msg confirm_install)" reply || true
case "${reply,,}" in
  j|ja|y|yes) ;;  # continue
  *) msg aborting; exit 1;;
esac

msg checking_prereq
for c in curl systemctl usermod id awk getent; do
  if ! need_cmd "$c"; then
    echo "Missing: $c"; exit 1
  fi
done

msg installing_deps
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y python3 python3-smbus i2c-tools mpc

msg enabling_i2c
if command -v raspi-config >/dev/null 2>&1; then
  raspi-config nonint do_i2c 0 || true
else
  grep -q '^dtparam=i2c_arm=on' /boot/config.txt || echo 'dtparam=i2c_arm=on' >> /boot/config.txt
  grep -q '^i2c-dev' /etc/modules || echo 'i2c-dev' >> /etc/modules
fi

# Choose service user
msg choosing_user
SERVICE_USER="${OVERRIDE_USER:-}"
if [[ -z "${SERVICE_USER}" ]]; then
  if id -u phoniebox >/dev/null 2>&1; then SERVICE_USER="phoniebox"; fi
fi
if [[ -z "${SERVICE_USER}" ]]; then
  if id -u pi >/dev/null 2>&1; then SERVICE_USER="pi"; fi
fi
if [[ -z "${SERVICE_USER}" ]]; then
  # list non-system users (UID>=1000)
  mapfile -t CANDIDATES < <(awk -F: '$3>=1000 && $7!="/usr/sbin/nologin" && $7!="/bin/false"{print $1}' /etc/passwd)
  if [[ ${#CANDIDATES[@]} -eq 0 ]]; then
    msg none_users; exit 1
  fi
  echo
  msg select_user_prompt
  i=1
  for u in "${CANDIDATES[@]}"; do echo "  $i) $u"; i=$((i+1)); done
  read -r -p "> " idx
  if [[ -n "${idx}" && "${idx}" =~ ^[0-9]+$ && ${idx} -ge 1 && ${idx} -le ${#CANDIDATES[@]} ]]; then
    SERVICE_USER="${CANDIDATES[$((idx-1))]}"
  else
    read -r -p "$(msg enter_user)" SERVICE_USER
    [[ -z "${SERVICE_USER}" ]] && msg aborting && exit 1
    getent passwd "${SERVICE_USER}" >/dev/null || { msg invalid_user; exit 1; }
  fi
fi
usermod -aG i2c "${SERVICE_USER}" || true

msg downloading
install -Dm755 /dev/null /usr/local/bin/phonie-gyro.py
curl -fsSL "${RAW_BASE}/src/phonie-gyro.py" -o /usr/local/bin/phonie-gyro.py
chmod +x /usr/local/bin/phonie-gyro.py

install -Dm755 /dev/null /usr/local/bin/phonie-gyro-setup
curl -fsSL "${RAW_BASE}/src/phonie-gyro-setup" -o /usr/local/bin/phonie-gyro-setup
chmod +x /usr/local/bin/phonie-gyro-setup

# Config – create if absent; also write [ui] lang
CONF_PATH="/etc/phonie-gyro.conf"
if [[ ! -f "${CONF_PATH}" ]]; then
  install -Dm644 /dev/null "${CONF_PATH}"
  curl -fsSL "${RAW_BASE}/etc/phonie-gyro.conf.default" -o "${CONF_PATH}"
fi
# Ensure a [ui] section with lang
grep -q '^\[ui\]' "${CONF_PATH}" 2>/dev/null || printf "\n[ui]\n" >> "${CONF_PATH}"
if grep -q '^lang=' "${CONF_PATH}"; then
  sed -i "s/^lang=.*/lang=${LANG_CHOICE}/" "${CONF_PATH}"
else
  echo "lang=${LANG_CHOICE}" >> "${CONF_PATH}"
fi

# systemd unit (template %USER%)
SERVICE_NAME="phonie-gyro.service"
TMP_SERVICE="$(mktemp)"
curl -fsSL "${RAW_BASE}/systemd/${SERVICE_NAME}" -o "${TMP_SERVICE}"
sed -i "s/%USER%/${SERVICE_USER}/g" "${TMP_SERVICE}"
install -Dm644 "${TMP_SERVICE}" "/etc/systemd/system/${SERVICE_NAME}"
rm -f "${TMP_SERVICE}"

msg systemd_ops
systemctl daemon-reload
if [[ -z "${NO_START:-}" ]]; then
  systemctl enable --now "${SERVICE_NAME}"
else
  systemctl enable "${SERVICE_NAME}"
fi

echo
msg finished
echo "$(msg user_line)${SERVICE_USER}"
msg setup_helper
msg live_logs
msg maybe_reboot
