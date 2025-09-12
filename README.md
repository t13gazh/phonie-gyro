# Phonie-Gyro

**Gyroskop-Steuerung für Phoniebox**

Erweitere deine Phoniebox um eine intuitive Gestensteuerung! Kippe die Box einfach in verschiedene Richtungen, um die Musik zu steuern.

[![Version](https://img.shields.io/badge/version-1.1.0-blue.svg)](https://github.com/t13gazh/phonie-gyro)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Raspberry Pi](https://img.shields.io/badge/Raspberry%20Pi-compatible-red.svg)](https://www.raspberrypi.org/)

## 🎵 Gestensteuerung

- **Nach vorne kippen** → Play/Pause
- **Nach hinten kippen** → Stop
- **Nach rechts kippen** → Nächster Titel
- **Nach links kippen** → Vorheriger Titel

## ✨ Features

- **Plug & Play**: Einfache Installation mit einem Befehl
- **Mehrsprachig**: Deutsch und Englisch
- **Intelligente Kalibrierung**: Automatische Erkennung der Box-Orientierung
- **Anpassbare Sensibilität**: Drei Profile (leicht, mittel, robust)
- **Parallel zu RFID**: Funktioniert gleichzeitig mit RFID-Karten
- **Robuste Filterung**: Verhindert versehentliche Auslösungen
- **Logging**: Optional CSV-Export der Sensordaten

## 🚀 Schnellstart

### Installation

```bash
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-install.sh | sudo bash
```

### Deinstallation

```bash
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-uninstall.sh | sudo bash
```

## 📋 Voraussetzungen

- **Raspberry Pi** mit Raspberry Pi OS (Legacy) 32-bit
- **Phoniebox** (RPi-Jukebox-RFID v2.8.0+)
- **MPU6050** Gyroskop-Sensor
- **I2C-Interface** aktiviert

## 🔧 Hardware-Setup

### Benötigte Komponenten

- **MPU6050 Gyroskop-Sensor**: [PLATZHALTER FÜR SHOP-LINK]

### Verkabelung

| MPU6050 Pin | Raspberry Pi Pin | Funktion |
|-------------|------------------|----------|
| VCC         | Pin 1 (3.3V)     | Stromversorgung |
| GND         | Pin 6 (GND)      | Masse |
| SCL         | Pin 5 (GPIO3)    | I2C Clock |
| SDA         | Pin 3 (GPIO2)    | I2C Data |

**Wichtig**: Verwende 3.3V, nicht 5V!

### Detaillierte Anleitung

Siehe [Hardware-Setup-Anleitung](docs/de/hardware-setup.md) für eine vollständige Anleitung mit Bildern und Troubleshooting.

## ⚙️ Konfiguration

### Einrichtungsassistent

**Automatische Installation (nicht-interaktiv)**:
```bash
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-install.sh | sudo bash
```
Nach der Installation starte den Einrichtungsassistenten manuell:
```bash
sudo /usr/local/bin/phonie-gyro-setup
```

**Interaktive Installation**:
```bash
sudo ./phonie-gyro-install.sh
```
Der Einrichtungsassistent startet automatisch nach der Installation.

**Kalibrierungsschritte**:
1. **Neutral-Position**: Halte die Box in der gewünschten Grundposition still
2. **Vorne-Kippen**: Kippe die Box deutlich nach vorne
3. **Rechts-Kippen**: Kippe die Box deutlich nach rechts
4. **Sensibilität wählen**: Wähle zwischen leicht, mittel oder robust
5. **Feineinstellungen**: Optional weitere Parameter anpassen

### Manuelle Konfiguration

Die Konfiguration wird in `/etc/phonie-gyro.conf` gespeichert:

```ini
[orientation]
swap_axes = false
pitch_sign = 1
roll_sign = 1

[gestures]
roll_trig = 14
pitch_trig = 16
axis_margin = 8
gesture_dwell_ms = 300
debounce_ms = 900
neutral_deg = 10
neutral_dwell_ms = 700
warmup_ms = 2000
rearm_mode = neutral_only

[filter]
loop_hz = 25
alpha = 0.16
stable_window_ms = 1200
step_max_deg = 0.8
g_min = 0.7
g_max = 1.3

[logging]
heartbeat_ms = 5000
csv_path = 
```

## 🎛️ Service verwalten

```bash
# Service starten
sudo systemctl start phonie-gyro.service

# Service stoppen
sudo systemctl stop phonie-gyro.service

# Service-Status prüfen
sudo systemctl status phonie-gyro.service

# Logs anzeigen
journalctl -u phonie-gyro -f

# Service aktivieren (Autostart)
sudo systemctl enable phonie-gyro.service
```

## 🔍 Troubleshooting

### Häufige Probleme

**Service startet nicht**:
```bash
# I2C-Status prüfen
sudo i2cdetect -y 1
# Erwartete Ausgabe: 68 (MPU6050-Adresse)
```

**Gesten werden nicht erkannt**:
```bash
# Setup-Assistent erneut ausführen
sudo /usr/local/bin/phonie-gyro-setup
```

**Falsche Gesten-Richtung**:
```bash
# Orientierung neu kalibrieren
sudo /usr/local/bin/phonie-gyro-setup
```

### Vollständige Troubleshooting-Anleitung

Siehe [Troubleshooting-Guide](docs/de/troubleshooting.md) für detaillierte Lösungen.

## 📊 Logging und Monitoring

### CSV-Logging aktivieren

```ini
[logging]
csv_path = /var/log/phonie-gyro-data.csv
```

### Logs analysieren

```bash
# Live-Logs anzeigen
journalctl -u phonie-gyro -f

# CSV-Daten analysieren
tail -f /var/log/phonie-gyro-data.csv
```

## 🔧 Erweiterte Konfiguration

### Sensibilitäts-Profile

- **Leicht**: Kleine Kippwinkel, schnelle Reaktion
- **Mittel**: Ausgewogen (empfohlen)
- **Robust**: Größere Winkel, fehlsicher

### Re-Arm Verhalten

- **Neutral Only**: Re-Arm nur in Neutral-Position (fehlsicher)
- **Neutral + Stable**: Re-Arm auch bei ruhigen kleinen Drifts

### Filter-Parameter

- **`alpha`**: Filterkoeffizient (0.0-1.0, niedriger = mehr Glättung)
- **`loop_hz`**: Abtastfrequenz (Hz)
- **`stable_window_ms`**: Zeitfenster für Stabilitätsprüfung

## 🤝 Kompatibilität

### Unterstützte Systeme
- Raspberry Pi OS (Legacy) 32-bit
- Alle Raspberry Pi Modelle (1, 2, 3, 4, Zero)

### Phoniebox-Integration
- RPi-Jukebox-RFID v2.8.0+
- Funktioniert parallel zu RFID-Karten
- Keine Konflikte mit bestehenden Funktionen

### Bekannte Einschränkungen
- I2C-Interface muss aktiviert sein
- GPIO2 und GPIO3 werden für I2C verwendet
- Keine Kompatibilität mit anderen I2C-Geräten an denselben Pins

## 📝 Changelog

### Version 1.1.0
- **Bugfixes**: Installationsscript hängt nicht mehr
- **Neue Features**: Nicht-interaktive Installation über curl
- **Verbesserungen**: Bessere Fehlerbehandlung und Interaktivitätserkennung
- **Dokumentation**: Vollständige mehrsprachige Dokumentation
- **Setup-Assistent**: Automatische Erkennung von interaktiven/nicht-interaktiven Modi

### Version 1.0.0
- Erste stabile Version
- Mehrsprachige Unterstützung (DE/EN)
- Automatische Installation und Deinstallation
- Intelligente Kalibrierung
- Anpassbare Sensibilitäts-Profile
- CSV-Logging
- Vollständige Dokumentation

## 📄 Lizenz

Dieses Projekt steht unter der MIT-Lizenz. Siehe [LICENSE](LICENSE) für Details.

## 🙏 Danksagungen

- **Phoniebox-Community** für das großartige Basis-Projekt
- **Adafruit** für die MPU6050-Bibliothek
- **Raspberry Pi Foundation** für die Hardware-Plattform

## 🐛 Fehler melden

Falls du Probleme findest:

1. Überprüfe die [Troubleshooting-Anleitung](docs/de/troubleshooting.md)
2. Sammle Logs: `journalctl -u phonie-gyro --since "1 hour ago"`
3. Erstelle ein [Issue](https://github.com/t13gazh/phonie-gyro/issues) mit:
   - Beschreibung des Problems
   - Log-Dateien
   - System-Informationen
   - Schritte zur Reproduktion

## 💡 Beitragen

Verbesserungen und Bugfixes sind willkommen! Bitte:

1. Fork das Repository
2. Erstelle einen Feature-Branch
3. Committe deine Änderungen
4. Erstelle einen Pull Request

## 📞 Support

- **GitHub Issues**: [Issues](https://github.com/t13gazh/phonie-gyro/issues)
- **Dokumentation**: [Wiki](https://github.com/t13gazh/phonie-gyro/wiki)
- **Community**: [Phoniebox-Forum](https://forum-raspberrypi.de/forum/thread/9366-taster-blockiert-i2c/)

---

**Viel Spaß mit deiner gestensteuerbaren Phoniebox! 🎵**

---

## 🌐 Sprache / Language

- 🇩🇪 [Deutsch](docs/de/README.md) - Vollständige Dokumentation auf Deutsch
- 🇺🇸 [English](docs/en/README.md) - Complete documentation in English