# Hardware Setup for Phonie-Gyro

## Overview

Phonie-Gyro extends your Phoniebox with gyroscope control. By tilting the box, you can control the music:
- **Tilt forward**: Play/Pause
- **Tilt backward**: Stop
- **Tilt right**: Next track
- **Tilt left**: Previous track

## Required Hardware

### MPU6050 Gyroscope Sensor

**Recommended Module**: [PLACEHOLDER FOR SHOP LINK]

The MPU6050 is a 6-axis sensor (3-axis gyroscope + 3-axis accelerometer) that communicates via I2C.

**Technical Specifications:**
- Operating voltage: 3.3V
- Communication: I2C
- Resolution: 16-bit
- Measurement range: ±2g to ±16g (acceleration), ±250°/s to ±2000°/s (gyroscope)

## Wiring

### Pin Assignment MPU6050 → Raspberry Pi

| MPU6050 Pin | Raspberry Pi Pin | Function |
|-------------|------------------|----------|
| VCC         | Pin 1 (3.3V)     | Power supply |
| GND         | Pin 6 (GND)      | Ground |
| SCL         | Pin 5 (GPIO3)    | I2C Clock |
| SDA         | Pin 3 (GPIO2)    | I2C Data |

### Wiring Diagram

```
MPU6050          Raspberry Pi
┌─────────┐      ┌─────────────┐
│ VCC     │──────│ Pin 1 (3.3V)│
│ GND     │──────│ Pin 6 (GND) │
│ SCL     │──────│ Pin 5 (GPIO3)│
│ SDA     │──────│ Pin 3 (GPIO2)│
└─────────┘      └─────────────┘
```

### Important Notes

1. **Voltage**: The MPU6050 requires 3.3V, not 5V!
2. **Pull-up Resistors**: Most MPU6050 modules already have integrated pull-up resistors
3. **Cable Quality**: Use short, shielded cables for better signal quality
4. **Mechanical Mounting**: Mount the sensor firmly to the Phoniebox so it moves with it

## Installation

### 1. Connect Hardware

1. Turn off the Raspberry Pi
2. Connect the MPU6050 as described above
3. Check all connections
4. Turn on the Raspberry Pi

### 2. Install Software

```bash
# Download and run installer
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-install.sh | sudo bash
```

### 3. Calibration

After installation, the setup assistant starts automatically:

```bash
sudo /usr/local/bin/phonie-gyro-setup
```

**Calibration Steps:**
1. **Neutral Position**: Hold the box still in the desired base position
2. **Forward Tilt**: Tilt the box clearly forward
3. **Right Tilt**: Tilt the box clearly to the right
4. **Choose Sensitivity**: Select between light, medium, or robust
5. **Fine Settings**: Optionally adjust further parameters

## Configuration

Configuration is stored in `/etc/phonie-gyro.conf` and can be adjusted at any time.

### Important Parameters

- **`roll_trig` / `pitch_trig`**: Minimum angle for gesture recognition (in degrees)
- **`gesture_dwell_ms`**: How long the gesture must be held (in milliseconds)
- **`debounce_ms`**: Pause between gestures (in milliseconds)
- **`neutral_deg`**: Tolerance range for neutral position (in degrees)

### Service Management

```bash
# Start service
sudo systemctl start phonie-gyro.service

# Stop service
sudo systemctl stop phonie-gyro.service

# Check service status
sudo systemctl status phonie-gyro.service

# View logs
journalctl -u phonie-gyro -f
```

## Compatibility

### Supported Systems
- Raspberry Pi OS (Legacy) 32-bit
- All Raspberry Pi models (1, 2, 3, 4, Zero)

### Compatible Phoniebox Versions
- RPi-Jukebox-RFID v2.8.0 and newer
- Works parallel to RFID cards

### Known Limitations
- I2C interface must be enabled
- GPIO2 and GPIO3 are used for I2C
- No compatibility with other I2C devices on the same pins

## Advanced Configuration

### Enable CSV Logging

To log sensor data, add to the configuration:

```ini
[logging]
csv_path = /var/log/phonie-gyro-data.csv
```

### Fine Settings

For advanced users, further parameters can be adjusted:

- **`alpha`**: Filter coefficient (0.0-1.0, lower = more smoothing)
- **`stable_window_ms`**: Time window for stability check
- **`step_max_deg`**: Maximum step size for stability check
- **`g_min` / `g_max`**: Validity range for acceleration measurements

## Security

- The service runs as user `pi`
- No root privileges required for operation
- I2C access is regulated via system permissions
- Configuration file is only writable by root

---

## 🌐 Language / Sprache

- 🇺🇸 [English](hardware-setup.md) (current)
- 🇩🇪 [Deutsch](../de/hardware-setup.md)
