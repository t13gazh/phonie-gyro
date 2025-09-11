#!/usr/bin/env bash
set -Eeuo pipefail
SERVICE_NAME="phonie-gyro.service"
if [[ $EUID -ne 0 ]]; then
  echo "Please run as root (sudo)." ; exit 1
fi

systemctl stop "${SERVICE_NAME}" || true
systemctl disable "${SERVICE_NAME}" || true
rm -f "/etc/systemd/system/${SERVICE_NAME}"
systemctl daemon-reload

rm -f /usr/local/bin/phonie-gyro.py
rm -f /usr/local/bin/phonie-gyro-setup

echo "Configuration at /etc/phonie-gyro.conf was kept."
echo "Remove it completely via: sudo rm /etc/phonie-gyro.conf"
echo "Uninstalled."
