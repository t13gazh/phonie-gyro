# Hardware-Setup für Phonie-Gyro

## Überblick

Phonie-Gyro erweitert deine Phoniebox um eine Gyroskop-Steuerung. Durch Kippen der Box kannst du die Musik steuern:
- **Nach vorne kippen**: Play/Pause
- **Nach hinten kippen**: Stop
- **Nach rechts kippen**: Nächster Titel
- **Nach links kippen**: Vorheriger Titel

## Benötigte Hardware

### MPU6050 Gyroskop-Sensor

**Empfohlenes Modul**: [PLATZHALTER FÜR SHOP-LINK]

Der MPU6050 ist ein 6-Achsen-Sensor (3-Achsen Gyroskop + 3-Achsen Beschleunigungssensor), der über I2C kommuniziert.

**Technische Daten:**
- Betriebsspannung: 3.3V
- Kommunikation: I2C
- Auflösung: 16-bit
- Messbereich: ±2g bis ±16g (Beschleunigung), ±250°/s bis ±2000°/s (Gyroskop)

## Verkabelung

### Pin-Belegung MPU6050 → Raspberry Pi

| MPU6050 Pin | Raspberry Pi Pin | Funktion |
|-------------|------------------|----------|
| VCC         | Pin 1 (3.3V)     | Stromversorgung |
| GND         | Pin 6 (GND)      | Masse |
| SCL         | Pin 5 (GPIO3)    | I2C Clock |
| SDA         | Pin 3 (GPIO2)    | I2C Data |

### Verkabelungsdiagramm

```
MPU6050          Raspberry Pi
┌─────────┐      ┌─────────────┐
│ VCC     │──────│ Pin 1 (3.3V)│
│ GND     │──────│ Pin 6 (GND) │
│ SCL     │──────│ Pin 5 (GPIO3)│
│ SDA     │──────│ Pin 3 (GPIO2)│
└─────────┘      └─────────────┘
```

### Wichtige Hinweise

1. **Spannung beachten**: Der MPU6050 benötigt 3.3V, nicht 5V!
2. **Pull-up Widerstände**: Die meisten MPU6050-Module haben bereits Pull-up Widerstände integriert
3. **Kabelqualität**: Verwende kurze, abgeschirmte Kabel für bessere Signalqualität
4. **Mechanische Befestigung**: Befestige den Sensor fest an der Phoniebox, damit er sich mitbewegt

## Installation

### 1. Hardware anschließen

1. Schalte den Raspberry Pi aus
2. Schließe den MPU6050 wie oben beschrieben an
3. Überprüfe alle Verbindungen
4. Schalte den Raspberry Pi ein

### 2. Software installieren

```bash
# Installer herunterladen und ausführen
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-install.sh | sudo bash
```

### 3. Kalibrierung

Nach der Installation startet automatisch der Einrichtungsassistent:

```bash
sudo /usr/local/bin/phonie-gyro-setup
```

**Kalibrierungsschritte:**
1. **Neutral-Position**: Halte die Box in der gewünschten Grundposition still
2. **Vorne-Kippen**: Kippe die Box deutlich nach vorne
3. **Rechts-Kippen**: Kippe die Box deutlich nach rechts
4. **Sensibilität wählen**: Wähle zwischen leicht, mittel oder robust
5. **Feineinstellungen**: Optional weitere Parameter anpassen

## Konfiguration

Die Konfiguration wird in `/etc/phonie-gyro.conf` gespeichert und kann jederzeit angepasst werden.

### Wichtige Parameter

- **`roll_trig` / `pitch_trig`**: Mindestwinkel für Gestenerkennung (in Grad)
- **`gesture_dwell_ms`**: Wie lange die Geste gehalten werden muss (in Millisekunden)
- **`debounce_ms`**: Pause zwischen Gesten (in Millisekunden)
- **`neutral_deg`**: Toleranzbereich für Neutral-Position (in Grad)

### Service verwalten

```bash
# Service starten
sudo systemctl start phonie-gyro.service

# Service stoppen
sudo systemctl stop phonie-gyro.service

# Service-Status prüfen
sudo systemctl status phonie-gyro.service

# Logs anzeigen
journalctl -u phonie-gyro -f
```

## Kompatibilität

### Unterstützte Systeme
- Raspberry Pi OS (Legacy) 32-bit
- Alle Raspberry Pi Modelle (1, 2, 3, 4, Zero)

### Kompatible Phoniebox-Versionen
- RPi-Jukebox-RFID v2.8.0 und neuer
- Funktioniert parallel zu RFID-Karten

### Bekannte Einschränkungen
- I2C-Interface muss aktiviert sein
- GPIO2 und GPIO3 werden für I2C verwendet
- Keine Kompatibilität mit anderen I2C-Geräten an denselben Pins

## Erweiterte Konfiguration

### CSV-Logging aktivieren

Um die Sensordaten zu protokollieren, füge in der Konfiguration hinzu:

```ini
[logging]
csv_path = /var/log/phonie-gyro-data.csv
```

### Feineinstellungen

Für fortgeschrittene Benutzer können weitere Parameter angepasst werden:

- **`alpha`**: Filterkoeffizient (0.0-1.0, niedriger = mehr Glättung)
- **`stable_window_ms`**: Zeitfenster für Stabilitätsprüfung
- **`step_max_deg`**: Maximale Schrittgröße für Stabilitätsprüfung
- **`g_min` / `g_max`**: Gültigkeitsbereich für Beschleunigungsmessungen

## Sicherheit

- Der Service läuft als Benutzer `pi`
- Keine Root-Rechte erforderlich für den Betrieb
- I2C-Zugriff wird über Systemberechtigungen geregelt
- Konfigurationsdatei ist nur für Root schreibbar

---

## 🌐 Sprache / Language

- 🇩🇪 [Deutsch](hardware-setup.md) (aktuell)
- 🇺🇸 [English](../en/hardware-setup.md)
