# Troubleshooting für Phonie-Gyro

## Häufige Probleme und Lösungen

### 1. Service startet nicht

**Symptom**: Der Service startet nicht oder stürzt ab

**Lösung**:
```bash
# Service-Status prüfen
sudo systemctl status phonie-gyro.service

# Detaillierte Logs anzeigen
journalctl -u phonie-gyro -f

# Service manuell starten
sudo systemctl start phonie-gyro.service
```

**Mögliche Ursachen**:
- I2C ist nicht aktiviert
- MPU6050 ist nicht angeschlossen
- Falsche Verkabelung
- Python-Abhängigkeiten fehlen

### 2. I2C-Fehler

**Symptom**: Fehlermeldung "I2C init error" oder "Permission denied"

**Lösung**:
```bash
# I2C-Status prüfen
sudo raspi-config
# Wähle: Interfacing Options → I2C → Enable

# I2C-Geräte auflisten
sudo i2cdetect -y 1

# Erwartete Ausgabe: 68 (MPU6050-Adresse)
```

**Troubleshooting**:
- Überprüfe die Verkabelung (SDA/SCL)
- Stelle sicher, dass 3.3V verwendet wird
- Prüfe, ob andere I2C-Geräte konfliktieren

### 3. Gesten werden nicht erkannt

**Symptom**: Kippen der Box löst keine Aktionen aus

**Lösung**:
```bash
# Setup-Assistent erneut ausführen
sudo /usr/local/bin/phonie-gyro-setup

# Sensibilität erhöhen (kleinere Winkel)
# In der Konfiguration: roll_trig und pitch_trig verringern
```

**Mögliche Ursachen**:
- Sensor ist nicht kalibriert
- Sensibilität zu niedrig
- Box ist zu schwer zu kippen
- Falsche Orientierung erkannt

### 4. Gesten feuern zu leicht

**Symptom**: Bereits kleine Bewegungen lösen Aktionen aus

**Lösung**:
```bash
# Setup-Assistent erneut ausführen
sudo /usr/local/bin/phonie-gyro-setup

# Robustes Profil wählen
# Oder manuell in der Konfiguration:
# roll_trig und pitch_trig erhöhen
```

### 5. Falsche Gesten-Richtung

**Symptom**: Kippen nach vorne löst "Nächster Titel" aus statt "Play/Pause"

**Lösung**:
```bash
# Setup-Assistent erneut ausführen
sudo /usr/local/bin/phonie-gyro-setup

# Orientierung neu kalibrieren
# Achte darauf, die Box exakt in die angegebenen Richtungen zu kippen
```

### 5.1. Setup-Assistent startet nicht automatisch

**Symptom**: Nach der Installation startet der Setup-Assistent nicht automatisch

**Lösung**:
```bash
# Setup-Assistent manuell starten
sudo /usr/local/bin/phonie-gyro-setup
```

### 6. Service läuft, aber MPD reagiert nicht

**Symptom**: Gesten werden erkannt, aber Musik wird nicht gesteuert

**Lösung**:
```bash
# MPD-Status prüfen
systemctl status mpd

# MPD starten falls nötig
sudo systemctl start mpd

# MPD-Konfiguration prüfen
cat /etc/mpd.conf | grep -E "(music_directory|playlist_directory)"
```

### 7. Performance-Probleme

**Symptom**: Hohe CPU-Last oder verzögerte Reaktionen

**Lösung**:
```bash
# Loop-Frequenz reduzieren
# In /etc/phonie-gyro.conf:
# loop_hz = 15  # statt 25

# Filter aggressiver machen
# alpha = 0.1  # statt 0.16
```

### 8. Konfigurationsdatei beschädigt

**Symptom**: Service startet nicht oder verhält sich seltsam

**Lösung**:
```bash
# Konfiguration zurücksetzen
sudo rm /etc/phonie-gyro.conf

# Setup-Assistent erneut ausführen
sudo /usr/local/bin/phonie-gyro-setup
```

### 9. MPU6050 wird nicht erkannt

**Symptom**: i2cdetect zeigt keine Geräte an

**Lösung**:
```bash
# I2C-Bus prüfen
sudo i2cdetect -y 1

# Erwartete Ausgabe: 68 (MPU6050)
# Falls leer: Verkabelung prüfen

# I2C-Tools installieren falls nötig
sudo apt-get install i2c-tools
```

**Verkabelung prüfen**:
- VCC → Pin 1 (3.3V)
- GND → Pin 6 (GND)
- SCL → Pin 5 (GPIO3)
- SDA → Pin 3 (GPIO2)

### 10. Python-Abhängigkeiten fehlen

**Symptom**: "ModuleNotFoundError" oder ähnliche Python-Fehler

**Lösung**:
```bash
# Abhängigkeiten installieren
sudo apt-get update
sudo apt-get install python3-pip python3-smbus
sudo pip3 install adafruit-circuitpython-mpu6050

# Service neu starten
sudo systemctl restart phonie-gyro.service
```

## Debugging-Tipps

### 1. Logs analysieren

```bash
# Live-Logs anzeigen
journalctl -u phonie-gyro -f

# Logs der letzten Stunde
journalctl -u phonie-gyro --since "1 hour ago"

# Installations-Logs
cat /var/log/phonie-gyro-install.log
```

### 2. CSV-Logging aktivieren

```bash
# In /etc/phonie-gyro.conf:
[logging]
csv_path = /var/log/phonie-gyro-data.csv

# Service neu starten
sudo systemctl restart phonie-gyro.service

# Daten analysieren
tail -f /var/log/phonie-gyro-data.csv
```

### 3. Manueller Test

```bash
# Service stoppen
sudo systemctl stop phonie-gyro.service

# Script manuell ausführen
sudo python3 /usr/local/bin/phonie-gyro.py

# Ausgabe beobachten
```

### 4. I2C-Debugging

```bash
# I2C-Bus scannen
sudo i2cdetect -y 1

# I2C-Register lesen (MPU6050)
sudo i2cget -y 1 0x68 0x75

# Erwartete Ausgabe: 0x68 (WHO_AM_I Register)
```

## Häufige Fehlermeldungen

### "Permission denied" bei I2C
- **Ursache**: Benutzer `pi` hat keine I2C-Berechtigung
- **Lösung**: `sudo usermod -a -G i2c pi` und Neustart

### "Device or resource busy"
- **Ursache**: I2C-Bus wird von anderem Prozess verwendet
- **Lösung**: Andere I2C-Geräte temporär deaktivieren

### "No such file or directory: /dev/i2c-1"
- **Ursache**: I2C-Interface nicht aktiviert
- **Lösung**: `sudo raspi-config` → I2C aktivieren

### "ModuleNotFoundError: No module named 'smbus'"
- **Ursache**: Python-SMBus nicht installiert
- **Lösung**: `sudo apt-get install python3-smbus`

## Support

Falls die oben genannten Lösungen nicht helfen:

1. **Logs sammeln**:
   ```bash
   journalctl -u phonie-gyro --since "1 hour ago" > phonie-gyro-logs.txt
   ```

2. **System-Info sammeln**:
   ```bash
   uname -a > system-info.txt
   cat /etc/os-release >> system-info.txt
   ```

3. **Issue erstellen** auf GitHub mit:
   - Beschreibung des Problems
   - Log-Dateien
   - System-Informationen
   - Schritte zur Reproduktion

## Präventive Maßnahmen

- **Regelmäßige Updates**: `sudo apt-get update && sudo apt-get upgrade`
- **Backup der Konfiguration**: Kopiere `/etc/phonie-gyro.conf` vor Änderungen
- **Monitoring**: Überwache die Logs regelmäßig
- **Hardware-Check**: Überprüfe die Verkabelung bei Problemen

---

## 🌐 Sprache / Language

- 🇩🇪 [Deutsch](troubleshooting.md) (aktuell)
- 🇺🇸 [English](../en/troubleshooting.md)
