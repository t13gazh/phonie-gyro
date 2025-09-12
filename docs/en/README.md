# Phonie-Gyro

**Gyroscope Control for Phoniebox**

Extend your Phoniebox with intuitive gesture control! Simply tilt the box in different directions to control the music.

[![Version](https://img.shields.io/badge/version-1.1.0-blue.svg)](https://github.com/t13gazh/phonie-gyro)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![Raspberry Pi](https://img.shields.io/badge/Raspberry%20Pi-compatible-red.svg)](https://www.raspberrypi.org/)

## 🎵 Gesture Control

- **Tilt forward** → Play/Pause
- **Tilt backward** → Stop
- **Tilt right** → Next track
- **Tilt left** → Previous track

## ✨ Features

- **Plug & Play**: Simple installation with one command
- **Multilingual**: German and English
- **Intelligent Calibration**: Automatic box orientation detection
- **Adjustable Sensitivity**: Three profiles (light, medium, robust)
- **Parallel to RFID**: Works simultaneously with RFID cards
- **Robust Filtering**: Prevents accidental triggers
- **Logging**: Optional CSV export of sensor data

## 🚀 Quick Start

### Installation

```bash
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-install.sh | sudo bash
```

### Uninstallation

```bash
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-uninstall.sh | sudo bash
```

## 📋 Requirements

- **Raspberry Pi** with Raspberry Pi OS (Legacy) 32-bit
- **Phoniebox** (RPi-Jukebox-RFID v2.8.0+)
- **MPU6050** Gyroscope sensor
- **I2C interface** enabled

## 🔧 Hardware Setup

### Required Components

- **MPU6050 Gyroscope Sensor**: [PLACEHOLDER FOR SHOP LINK]

### Wiring

| MPU6050 Pin | Raspberry Pi Pin | Function |
|-------------|------------------|----------|
| VCC         | Pin 1 (3.3V)     | Power supply |
| GND         | Pin 6 (GND)      | Ground |
| SCL         | Pin 5 (GPIO3)    | I2C Clock |
| SDA         | Pin 3 (GPIO2)    | I2C Data |

**Important**: Use 3.3V, not 5V!

### Detailed Guide

See [Hardware Setup Guide](hardware-setup.md) for a complete guide with pictures and troubleshooting.

## ⚙️ Configuration

### Setup Assistant

**Automatic Installation (non-interactive)**:
```bash
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-install.sh | sudo bash
```
After installation, start the setup assistant manually:
```bash
sudo /usr/local/bin/phonie-gyro-setup
```

**Interactive Installation**:
```bash
sudo ./phonie-gyro-install.sh
```
The setup assistant starts automatically after installation.

**Calibration Steps**:
1. **Neutral Position**: Hold the box still in the desired base position
2. **Forward Tilt**: Tilt the box clearly forward
3. **Right Tilt**: Tilt the box clearly to the right
4. **Choose Sensitivity**: Select between light, medium, or robust
5. **Fine Settings**: Optionally adjust further parameters

### Manual Configuration

Configuration is stored in `/etc/phonie-gyro.conf`:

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

## 🎛️ Service Management

```bash
# Start service
sudo systemctl start phonie-gyro.service

# Stop service
sudo systemctl stop phonie-gyro.service

# Check service status
sudo systemctl status phonie-gyro.service

# View logs
journalctl -u phonie-gyro -f

# Enable service (autostart)
sudo systemctl enable phonie-gyro.service
```

## 🔍 Troubleshooting

### Common Problems

**Service won't start**:
```bash
# Check I2C status
sudo i2cdetect -y 1
# Expected output: 68 (MPU6050 address)
```

**Gestures not recognized**:
```bash
# Run setup assistant again
sudo /usr/local/bin/phonie-gyro-setup
```

**Wrong gesture direction**:
```bash
# Recalibrate orientation
sudo /usr/local/bin/phonie-gyro-setup
```

### Complete Troubleshooting Guide

See [Troubleshooting Guide](troubleshooting.md) for detailed solutions.

## 📊 Logging and Monitoring

### Enable CSV Logging

```ini
[logging]
csv_path = /var/log/phonie-gyro-data.csv
```

### Analyze Logs

```bash
# View live logs
journalctl -u phonie-gyro -f

# Analyze CSV data
tail -f /var/log/phonie-gyro-data.csv
```

## 🔧 Advanced Configuration

### Sensitivity Profiles

- **Light**: Small tilt angles, fast response
- **Medium**: Balanced (recommended)
- **Robust**: Larger angles, fail-safe

### Re-arm Behavior

- **Neutral Only**: Re-arm only in neutral position (fail-safe)
- **Neutral + Stable**: Re-arm also with quiet small drifts

### Filter Parameters

- **`alpha`**: Filter coefficient (0.0-1.0, lower = more smoothing)
- **`loop_hz`**: Sampling frequency (Hz)
- **`stable_window_ms`**: Time window for stability check

## 🤝 Compatibility

### Supported Systems
- Raspberry Pi OS (Legacy) 32-bit
- All Raspberry Pi models (1, 2, 3, 4, Zero)

### Phoniebox Integration
- RPi-Jukebox-RFID v2.8.0+
- Works parallel to RFID cards
- No conflicts with existing functions

### Known Limitations
- I2C interface must be enabled
- GPIO2 and GPIO3 are used for I2C
- No compatibility with other I2C devices on the same pins

## 📝 Changelog

### Version 1.1.0
- **Bugfixes**: Installation script no longer hangs
- **New Features**: Non-interactive installation via curl
- **Improvements**: Better error handling and interactivity detection
- **Documentation**: Complete multilingual documentation
- **Setup Assistant**: Automatic detection of interactive/non-interactive modes

### Version 1.0.0
- First stable version
- Multilingual support (DE/EN)
- Automatic installation and uninstallation
- Intelligent calibration
- Adjustable sensitivity profiles
- CSV logging
- Complete documentation

## 📄 License

This project is licensed under the MIT License. See [LICENSE](../LICENSE) for details.

## 🙏 Acknowledgments

- **Phoniebox Community** for the great base project
- **Adafruit** for the MPU6050 library
- **Raspberry Pi Foundation** for the hardware platform

## 🐛 Bug Reports

If you find problems:

1. Check the [Troubleshooting Guide](troubleshooting.md)
2. Collect logs: `journalctl -u phonie-gyro --since "1 hour ago"`
3. Create an [Issue](https://github.com/t13gazh/phonie-gyro/issues) with:
   - Problem description
   - Log files
   - System information
   - Steps to reproduce

## 💡 Contributing

Improvements and bug fixes are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Create a pull request

## 📞 Support

- **GitHub Issues**: [Issues](https://github.com/t13gazh/phonie-gyro/issues)
- **Documentation**: [Wiki](https://github.com/t13gazh/phonie-gyro/wiki)
- **Community**: [Phoniebox Forum](https://forum-raspberrypi.de/forum/thread/9366-taster-blockiert-i2c/)

---

**Enjoy your gesture-controlled Phoniebox! 🎵**

---

## 🌐 Language / Sprache

- 🇺🇸 [English](README.md) (current)
- 🇩🇪 [Deutsch](../de/README.md)
