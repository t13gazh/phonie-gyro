# Phonie-Gyro (MPU-6050 tilt control for Phoniebox)
Control your phoniebox or mpd/mpc by gyroscope. Pan it. Tilt it. Shake it.

**DE · [EN below](#english)**

## Was ist das?
Steuere deine Phoniebox oder MPD mit sanften **Kippgesten** (neigen/kippen).
Beispiele:
- **Vorne kippen** → Play/Pause
- **Rechts/Links kippen** → Nächster/Vorheriger Titel
- **Hinten kippen** → Stop

Die Erkennung ist **robust gegen Zittern**, lernt eine **Neutral-Lage**, und du kannst die **Empfindlichkeit** mit einem einfachen Assistenten einstellen.

Getestet mit:
- Raspberry Pi 3B+ (32-bit, Bullseye legacy lite)
- **Phoniebox** (RPi-Jukebox-RFID 2.8.0)
- **MPU-6050** (I²C, Adresse 0x68)
- HiFiBerry Mini-Amp (I²S) – *ungetestet*
- RC522 (SPI) – nicht verändert

## Wie funktioniert das?
1. **Einzeiler starten** (siehe Installieren).
2. Der Installer erklärt **vorab**, was geändert wird (I²C aktivieren, Dateien, Dienst) und fragt dich **explizit** um **Bestätigung**.
3. Danach startest du `sudo phonie-gyro-setup`:
   - Stelle die Box normal hin → **Neutral-Lage**
   - Kippe **Vorne/Rechts** → Orientierung wird gelernt
   - Wähle **Empfindlichkeit** (Leicht/Normal/Stabil)
   - Optional **Feineinstellungen**
   - **Kurztest** zeigt nur erkannte Aktionen

## Installieren
### Schnell (pipe to bash)
```bash
curl -fsSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/install/install.sh
```

### Sicher (erst ansehen)
```bash
curl -fsSL -o install.sh https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/install/install.sh
```

**Optionen:**
- `--lang de|en`  Sprache erzwingen (sonst auto aus `$LANG`)
- `--user NAME`   Service-Benutzer vorgeben
- `--no-start`    Dienst nur installieren & aktivieren, nicht sofort starten

**Assistent starten:**
Kalibrierung und Einrichtung
```bash
sudo phonie-gyro-setup
```

**Logs (nur erkannte Aktionen):**
```bash
journalctl -u phonie-gyro -f | grep -E 'ACTION|ARM '
```

**Deinstallieren:**
```bash
curl -fsSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/install/uninstall.sh
```
> Die Datei `/etc/phonie-gyro.conf` bleibt erhalten (wie üblich).
> Vollständig entfernen: `sudo rm /etc/phonie-gyro.conf`

## Pin-Annahmen (nur Hinweise)
- **MPU-6050 (I²C)**: SDA=GPIO2 (Pin 3), SCL=GPIO3 (Pin 5), 3V3+GND
- **RC522 (SPI0, typisch)**: CE0=GPIO8 (24), SCLK=GPIO11 (23), MOSI=GPIO10 (19), MISO=GPIO9 (21), RST z. B. GPIO25 (22)
- **HiFiBerry Mini-Amp** nutzt I²S (GPIO 18–21); wir ändern daran nichts. *(aber noch ungetestet)*
- **OnOff SHIM** (typ. BCM17/4) o. andere HATs könnten Pins belegen – bitte beachten. *(noch ungetestet)*

## Mit was es zusammen funktioniert
- MPD/Phoniebox (getestet mit Phoniebox 2.8.0), jede Soundkarte die Phoniebox unterstützt
- Beliebige I²C-MPU-6050 (Adresse 0x68)

## Beiträge (Contributions)
- Pull Requests willkommen (Dokumentation, neue Gestenprofile, Verbesserungen an Setup-Texten).
- Bitte kurze Beschreibung, Pi/Phoniebox-Version, und Logs anfügen.

## Dank an
- **Phoniebox-Projekt** – https://github.com/MiczFlor/RPi-Jukebox-RFID
- Community-Guides & Inspiration aus der Raspberry-Welt (One-liner-Installer-Stil).


---

## English

### What is this?
Control your Phoniebox or MPD with gentle **tilt gestures**.
Examples:
- **Tilt forward** → Play/Pause
- **Tilt right/left** → Next/Previous track
- **Tilt back** → Stop

The detector is **steady** (rejects jitter), learns a **neutral pose**, and you set **sensitivity** via a simple assistant.

Tested with:
- Raspberry Pi 3B+ (32-bit, Bullseye legacy lite)
- **Phoniebox** (RPi-Jukebox-RFID 2.8.0)
- **MPU-6050** (I²C, addr 0x68)
- HiFiBerry Mini-Amp (I²S) – *not testet yet*
- RC522 (SPI) – untouched

### How it works (user view)
1. Run the **one-liner installer** (see Install).
2. The installer **explains** planned changes (enable I²C, files, service) and asks for **explicit confirmation**.
3. Then run `sudo phonie-gyro-setup`:
   - Place box normally → **Neutral pose**
   - Tilt **Front/Right** → orientation learned
   - Choose **sensitivity** (Light/Normal/Stable)
   - Optional **fine-tuning** (plain language)
   - **Short test** prints recognized actions only

### Install
**Quick**
```bash
curl -fsSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/install/install.sh
```

**Safer**
```bash
curl -fsSL -o install.sh https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/install/install.sh
```

**Options:**
- `--lang de|en`  force language (otherwise taken from `$LANG`)
- `--user NAME`   choose service user
- `--no-start`    install & enable, but do not start immediately

**Assistant:**
```bash
sudo phonie-gyro-setup
```

**Logs (actions only):**
```bash
journalctl -u phonie-gyro -f | grep -E 'ACTION|ARM '
```

**Uninstall:**
```bash
curl -fsSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/install/uninstall.sh
```
> `/etc/phonie-gyro.conf` is kept (as usual).
> Remove completely: `sudo rm /etc/phonie-gyro.conf`

### Pin assumptions (informational)
- **MPU-6050 (I²C)**: SDA=GPIO2 (pin 3), SCL=GPIO3 (pin 5), 3V3+GND
- **RC522 (SPI0, typical)**: CE0=GPIO8 (24), SCLK=GPIO11 (23), MOSI=GPIO10 (19), MISO=GPIO9 (21), RST e.g. GPIO25 (22)
- **HiFiBerry Mini-Amp** uses I²S (GPIO 18–21); untouched here, but *not testet yet*
- **OnOff SHIM** (typ. BCM17/4) or other HATs may use GPIOs – be mindful. *not testet*

### Works with
- MPD/Phoniebox (tested with Phoniebox 2.8.0), any sound card supported by Phoniebox
- Any I²C MPU-6050 (addr 0x68)

### Contributing
- PRs welcome (docs, gesture profiles, setup text improvements).
- Please include Pi/Phoniebox version and relevant logs.

### Thanks
- **Phoniebox project** – https://github.com/MiczFlor/RPi-Jukebox-RFID
- Raspberry community one-liner installer patterns.
