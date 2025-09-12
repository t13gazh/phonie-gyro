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
    ├── de/                            # Deutsche Dokumentation
    │   ├── README.md
    │   ├── hardware-setup.md
    │   ├── troubleshooting.md
    │   └── repository-structure.md
    └── en/                            # Englische Dokumentation
        ├── README.md
        ├── hardware-setup.md
        ├── troubleshooting.md
        └── repository-structure.md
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
- **`de/`**: Deutsche Dokumentation
  - **`README.md`**: Hauptdokumentation auf Deutsch
  - **`hardware-setup.md`**: Hardware-Setup-Anleitung auf Deutsch
  - **`troubleshooting.md`**: Troubleshooting-Guide auf Deutsch
  - **`repository-structure.md`**: Repository-Struktur auf Deutsch
- **`en/`**: Englische Dokumentation
  - **`README.md`**: Hauptdokumentation auf Englisch
  - **`hardware-setup.md`**: Hardware-Setup-Anleitung auf Englisch
  - **`troubleshooting.md`**: Troubleshooting-Guide auf Englisch
  - **`repository-structure.md`**: Repository-Struktur auf Englisch

## Installation

Das Repository wird über die Installationsscripts verwendet:

```bash
# Automatische Installation (nicht-interaktiv)
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-install.sh | sudo bash

# Interaktive Installation
sudo ./phonie-gyro-install.sh

# Deinstallation
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-uninstall.sh | sudo bash
```

**Nach der Installation**:
```bash
# Setup-Assistent manuell starten (bei automatischer Installation)
sudo /usr/local/bin/phonie-gyro-setup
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

Aktuelle Version: **1.1.0**

## Mehrsprachigkeit

Die Dokumentation ist in zwei Sprachen verfügbar:
- **Deutsch** (`docs/de/`): Vollständige Dokumentation auf Deutsch
- **Englisch** (`docs/en/`): Vollständige Dokumentation auf Englisch

Jede Sprachversion enthält:
- README.md mit Projektübersicht
- Hardware-Setup-Anleitung
- Troubleshooting-Guide
- Repository-Struktur

## Navigation

Die Sprachumschaltung erfolgt über Links am Ende jeder Dokumentationsseite:
- 🇩🇪 [Deutsch](README.md) (aktuell)
- 🇺🇸 [English](../en/README.md)

---

## 🌐 Sprache / Language

- 🇩🇪 [Deutsch](repository-structure.md) (aktuell)
- 🇺🇸 [English](../en/repository-structure.md)
