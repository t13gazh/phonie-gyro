# Repository-Struktur

```
phonie-gyro/
├── README.md                          # Hauptdokumentation
├── LICENSE                            # MIT-Lizenz
├── .gitignore                         # Git-Ignore-Datei
├── phonie-gyro-install.sh             # Installationsscript
├── phonie-gyro-uninstall.sh           # Deinstallationsscript
├── src/                               # Quellcode-Verzeichnis
│   ├── phonie-gyro.py                 # Hauptdaemon (MPU6050 → MPD)
│   ├── phonie-gyro-setup              # Einrichtungsassistent
│   ├── phonie-gyro.conf               # Standard-Konfiguration
│   └── phonie-gyro.service            # Systemd-Service-Datei
├── translations/                      # Mehrsprachige Übersetzungen
│   ├── de.json                        # Deutsche Übersetzungen
│   └── en.json                        # Englische Übersetzungen
└── docs/                              # Dokumentation
    ├── hardware-setup.md              # Hardware-Setup-Anleitung
    └── troubleshooting.md             # Troubleshooting-Guide
```

## Dateibeschreibungen

### Root-Verzeichnis
- **`README.md`**: Hauptdokumentation mit Installationsanleitung und Features
- **`LICENSE`**: MIT-Lizenz
- **`.gitignore`**: Git-Ignore-Datei für Python-Projekte
- **`phonie-gyro-install.sh`**: Einzeiler-Installationsscript
- **`phonie-gyro-uninstall.sh`**: Einzeiler-Deinstallationsscript

### src/ (Quellcode)
- **`phonie-gyro.py`**: Hauptdaemon, liest MPU6050-Daten und steuert MPD
- **`phonie-gyro-setup`**: Mehrsprachiger Einrichtungsassistent für Kalibrierung
- **`phonie-gyro.conf`**: Standard-Konfigurationsdatei
- **`phonie-gyro.service`**: Systemd-Service-Datei

### translations/ (Übersetzungen)
- **`de.json`**: Deutsche Übersetzungen für Installer und Setup
- **`en.json`**: Englische Übersetzungen für Installer und Setup

### docs/ (Dokumentation)
- **`hardware-setup.md`**: Detaillierte Hardware-Setup-Anleitung mit Verkabelung
- **`troubleshooting.md`**: Umfassender Troubleshooting-Guide

## Installation

Das Repository wird über die Installationsscripts verwendet:

```bash
# Installation
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-install.sh | sudo bash

# Deinstallation
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-uninstall.sh | sudo bash
```

## Entwicklung

Für die Entwicklung:

1. Repository klonen
2. Änderungen in den entsprechenden Dateien vornehmen
3. Tests durchführen
4. Pull Request erstellen

## Versionierung

Das Projekt verwendet Semantic Versioning (SemVer):
- **MAJOR**: Breaking Changes
- **MINOR**: Neue Features (backward compatible)
- **PATCH**: Bugfixes (backward compatible)

Aktuelle Version: **1.0.0**
