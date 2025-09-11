#!/usr/bin/env bash
# install.sh — Phonie-Gyro bootstrap installer (robust)
# - curl/wget fallback
# - multiple tarball URL fallbacks
# - optional git clone fallback
# - prints the exact URL used for debugging

set -Eeuo pipefail

# --- Settings (override via env) ---
GH_USER="${GH_USER:-t13gazh}"
GH_REPO="${GH_REPO:-phonie-gyro}"
GH_BRANCH="${GH_BRANCH:-main}"

APP_DIR="/opt/phonie-gyro"
BIN_DIR="/usr/local/bin"
SERVICE_NAME="phonie-gyro"
SERVICE_UNIT="/etc/systemd/system/${SERVICE_NAME}.service"
CONF_FILE="/etc/phonie-gyro.conf"
CONF_SAMPLE_NAME="phonie-gyro.conf.sample"
LOGROTATE_FILE="/etc/logrotate.d/phonie-gyro"
UDEV_RULE="/etc/udev/rules.d/99-phonie-gyro.rules"
BOOT_CONFIG="/boot/config.txt"
MODULES_FILE="/etc/modules"

LANG_CHOICE=""
ASSUME_YES=0
NO_START=0
FORCE_USER=""
DEBUG=0

for arg in "$@"; do
  case "$arg" in
    --lang=*) LANG_CHOICE="${arg#--lang=}" ;;
    --lang) echo "Error: --lang requires de|en"; exit 2 ;;
    -y|--yes) ASSUME_YES=1 ;;
    --no-start) NO_START=1 ;;
    --user=*) FORCE_USER="${arg#--user=}" ;;
    --user) echo "Error: --user requires a value"; exit 2 ;;
    --debug) DEBUG=1 ;;
    *) ;;
  esac
done

[[ $DEBUG -eq 1 ]] && set -x

detect_lang() {
  if [[ -n "$LANG_CHOICE" ]]; then
    case "$LANG_CHOICE" in
      de|DE|de_DE*) echo "de"; return;;
      en|EN|en_US*) echo "en"; return;;
    esac
  fi
  case "${LANG:-en}" in
    de*|DE*) echo "de" ;;
    *) echo "en" ;;
  esac
}
L=$(detect_lang)

say() {
  if [[ "$L" == "de" ]]; then
    case "$1" in
      need_root)         echo "Bitte als root ausführen (sudo).";;
      summary_head)      echo "Dieser Installer wird folgende Änderungen vornehmen:";;
      will_enable_i2c)   echo "• I²C aktivieren/absichern (markierter Block in /boot/config.txt & /etc/modules)";;
      will_install_bins) echo "• Skripte/Binaries nach ${BIN_DIR} kopieren";;
      will_install_app)  echo "• App-Dateien nach ${APP_DIR} kopieren";;
      will_install_svc)  echo "• systemd-Dienst ${SERVICE_NAME} installieren & aktivieren";;
      will_install_conf) echo "• Konfiguration ${CONF_FILE} anlegen (falls nicht vorhanden)";;
      will_install_more) echo "• udev/logrotate-Regeln (falls vorhanden) installieren";;
      pin_note)          echo "Hinweis zu Pins: MPU-6050 I²C (SDA=GPIO2, SCL=GPIO3). Prüfe Konflikte mit anderen HATs.";;
      service_user)      echo "• Dienstbenutzer wird ermittelt oder abgefragt";;
      confirm)           echo -n "Fortfahren und installieren? [y/N] ";;
      downloading)       echo "Lade Repository…";;
      trying_url)        echo "→ Versuche URL:";;
      extracting)        echo "Entpacke…";;
      installing)        echo "Installiere…";;
      done_reload)       echo "systemd neu geladen.";;
      done_enable)       echo "Dienst aktiviert.";;
      done_start)        echo "Dienst gestartet.";;
      skip_start)        echo "Dienststart übersprungen (--no-start).";;
      finished)          echo "Fertig. Du kannst die Einrichtung mit 'sudo phonie-gyro-setup' starten.";;
      select_user)       echo "Bitte Service-Benutzer eingeben (z. B. 'pi' oder 'phoniebox'):";;
      bad_user)          echo "Ungültiger Benutzername oder Benutzer existiert nicht.";;
      detected_user)     echo -n "Erkannter Dienstbenutzer: ";;
      fallback_user)     echo "Kein Standardbenutzer gefunden. Du wirst jetzt gefragt.";;
      dl_fail)           echo "Fehler beim Download. Prüfe Repo/Branch/Netzwerk. (s. URL oben)";;
      clone_fallback)    echo "Tarball-Download fehlgeschlagen. Versuche git clone als Fallback…";;
    esac
  else
    case "$1" in
      need_root)         echo "Please run as root (sudo).";;
      summary_head)      echo "This installer will make the following changes:";;
      will_enable_i2c)   echo "• Enable/safeguard I²C (marked block in /boot/config.txt & /etc/modules)";;
      will_install_bins) echo "• Copy scripts/binaries to ${BIN_DIR}";;
      will_install_app)  echo "• Copy app files to ${APP_DIR}";;
      will_install_svc)  echo "• Install & enable systemd service ${SERVICE_NAME}";;
      will_install_conf) echo "• Create ${CONF_FILE} if missing";;
      will_install_more) echo "• Install udev/logrotate rules if present";;
      pin_note)          echo "Pin note: MPU-6050 I²C (SDA=GPIO2, SCL=GPIO3). Check conflicts with other HATs.";;
      service_user)      echo "• Service user will be detected or asked";;
      confirm)           echo -n "Proceed with installation? [y/N] ";;
      downloading)       echo "Downloading repository…";;
      trying_url)        echo "→ Trying URL:";;
      extracting)        echo "Extracting…";;
      installing)        echo "Installing…";;
      done_reload)       echo "Reloaded systemd.";;
      done_enable)       echo "Service enabled.";;
      done_start)        echo "Service started.";;
      skip_start)        echo "Skipped starting service (--no-start).";;
      finished)          echo "Done. Start the setup with 'sudo phonie-gyro-setup'.";;
      select_user)       echo "Please enter the service user (e.g., 'pi' or 'phoniebox'):";;
      bad_user)          echo "Invalid username or user does not exist.";;
      detected_user)     echo -n "Detected service user: ";;
      fallback_user)     echo "No default user found. You will be prompted.";;
      dl_fail)           echo "Download failed. Check repo/branch/network. (see URL above)";;
      clone_fallback)    echo "Tarball download failed. Trying git clone as fallback…";;
    esac
  fi
}

require_root() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    say need_root
    exit 1
  fi
}
require_root

have() { command -v "$1" >/dev/null 2>&1; }

fetch_file() {
  # $1=url $2=out
  if have curl; then
    echo "$1" >&2
    curl -fL --retry 3 --retry-delay 1 -o "$2" "$1"
  elif have wget; then
    echo "$1" >&2
    wget -q -O "$2" "$1"
  else
    echo "Need curl or wget." >&2
    return 127
  fi
}

choose_service_user() {
  if [[ -n "$FORCE_USER" ]]; then
    if id -u "$FORCE_USER" >/dev/null 2>&1; then
      echo "$FORCE_USER"; return 0
    else
      say bad_user; exit 2
    fi
  fi
  for u in phoniebox pi; do
    if id -u "$u" >/dev/null 2>&1; then
      say detected_user; echo "$u"
      echo "$u"; return 0
    fi
  done
  say fallback_user
  read -r -p "$(say select_user; echo)" usr
  if id -u "$usr" >/dev/null 2>&1; then
    echo "$usr"; return 0
  else
    say bad_user; exit 2
  fi
}

enable_i2c_marked() {
  local begin="# phonie-gyro: begin"
  local end="# phonie-gyro: end"
  if [[ -w "$BOOT_CONFIG" ]]; then
    if ! grep -q "^${begin}$" "$BOOT_CONFIG"; then
      {
        echo "$begin"
        echo "dtparam=i2c_arm=on # added-by-phonie-gyro"
        echo "$end"
      } >> "$BOOT_CONFIG"
    fi
  fi
  if [[ -w "$MODULES_FILE" ]]; then
    if ! grep -q "^${begin}$" "$MODULES_FILE"; then
      {
        echo "$begin"
        echo "i2c-dev # added-by-phonie-gyro"
        echo "$end"
      } >> "$MODULES_FILE"
    fi
  fi
}

say summary_head
say will_enable_i2c
say will_install_bins
say will_install_app
say will_install_svc
say will_install_conf
say will_install_more
say service_user
say pin_note
if [[ $ASSUME_YES -eq 0 ]]; then
  say confirm
  read -r ans || ans=""
  case "$ans" in
    y|Y|yes|YES|ja|JA|j|J) ;;
    *) echo "Aborted."; exit 130;;
  esac
fi

USER_SVC=$(choose_service_user)

TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT
ARCHIVE="$TMPDIR/repo.tar.gz"

say downloading

# Try multiple tarball URLs
URLS=(
  "https://codeload.github.com/${GH_USER}/${GH_REPO}/tar.gz/refs/heads/${GH_BRANCH}"
  "https://github.com/${GH_USER}/${GH_REPO}/archive/refs/heads/${GH_BRANCH}.tar.gz"
  "https://codeload.github.com/${GH_USER}/${GH_REPO}/tar.gz/${GH_BRANCH}"
)
SUCCESS=0
for U in "${URLS[@]}"; do
  echo
  say trying_url
  echo "  $U"
  if fetch_file "$U" "$ARCHIVE"; then
    SUCCESS=1
    break
  fi
done

if [[ $SUCCESS -ne 1 ]]; then
  say clone_fallback
  if ! have git; then
    apt-get update -qq || true
    apt-get install -y git || true
  fi
  if have git; then
    git clone --depth 1 --branch "$GH_BRANCH" "https://github.com/${GH_USER}/${GH_REPO}.git" "$TMPDIR/repo"
    SRCDIR="$TMPDIR/repo"
  else
    say dl_fail
    exit 3
  fi
else
  say extracting
  tar -C "$TMPDIR" -xzf "$ARCHIVE"
  SRCDIR="$TMPDIR/${GH_REPO}-${GH_BRANCH}"
fi

say installing

mkdir -p "$APP_DIR"

if [[ -d "$SRCDIR/app" ]]; then
  cp -a "$SRCDIR/app/." "$APP_DIR/"
fi

for f in phonie-gyro phonie-gyro.py phonie-gyro-setup phonie-gyro-ctl phonie-gyro-test; do
  if [[ -e "$SRCDIR/bin/$f" ]]; then
    install -m 0755 "$SRCDIR/bin/$f" "$BIN_DIR/$f"
  fi
done

if [[ -e "$SRCDIR/etc/$CONF_SAMPLE_NAME" && ! -e "$CONF_FILE" ]]; then
  install -m 0644 "$SRCDIR/etc/$CONF_SAMPLE_NAME" "$CONF_FILE"
fi

if [[ -e "$SRCDIR/service/${SERVICE_NAME}.service" ]]; then
  sed "s|%SERVICE_USER%|${USER_SVC}|g" "$SRCDIR/service/${SERVICE_NAME}.service" > "$SERVICE_UNIT"
fi

if [[ -e "$SRCDIR/udev/99-phonie-gyro.rules" ]]; then
  install -m 0644 "$SRCDIR/udev/99-phonie-gyro.rules" "$UDEV_RULE"
  udevadm control --reload-rules || true
fi
if [[ -e "$SRCDIR/logrotate/phonie-gyro" ]]; then
  install -m 0644 "$SRCDIR/logrotate/phonie-gyro" "$LOGROTATE_FILE"
fi

enable_i2c_marked

systemctl daemon-reload || true
say done_reload
if [[ -e "$SERVICE_UNIT" ]]; then
  systemctl enable "$SERVICE_NAME".service || true
  say done_enable
  if [[ "$NO_START" -eq 0 ]]; then
    systemctl restart "$SERVICE_NAME".service || systemctl start "$SERVICE_NAME".service || true
    say done_start
  else
    say skip_start
  fi
fi

say finished
echo
echo "Repo: https://github.com/${GH_USER}/${GH_REPO}  (branch: ${GH_BRANCH})"
