# Troubleshooting for Phonie-Gyro

## Common Problems and Solutions

### 1. Service Won't Start

**Symptom**: Service doesn't start or crashes

**Solution**:
```bash
# Check service status
sudo systemctl status phonie-gyro.service

# View detailed logs
journalctl -u phonie-gyro -f

# Start service manually
sudo systemctl start phonie-gyro.service
```

**Possible Causes**:
- I2C is not enabled
- MPU6050 is not connected
- Wrong wiring
- Python dependencies missing

### 2. I2C Error

**Symptom**: Error message "I2C init error" or "Permission denied"

**Solution**:
```bash
# Check I2C status
sudo raspi-config
# Select: Interfacing Options → I2C → Enable

# List I2C devices
sudo i2cdetect -y 1

# Expected output: 68 (MPU6050 address)
```

**Troubleshooting**:
- Check wiring (SDA/SCL)
- Ensure 3.3V is used
- Check if other I2C devices conflict

### 3. Gestures Not Recognized

**Symptom**: Tilting the box doesn't trigger actions

**Solution**:
```bash
# Run setup assistant again
sudo /usr/local/bin/phonie-gyro-setup

# Increase sensitivity (smaller angles)
# In configuration: decrease roll_trig and pitch_trig
```

**Possible Causes**:
- Sensor is not calibrated
- Sensitivity too low
- Box is too heavy to tilt
- Wrong orientation detected

### 4. Gestures Fire Too Easily

**Symptom**: Small movements already trigger actions

**Solution**:
```bash
# Run setup assistant again
sudo /usr/local/bin/phonie-gyro-setup

# Choose robust profile
# Or manually in configuration:
# increase roll_trig and pitch_trig
```

### 5. Wrong Gesture Direction

**Symptom**: Tilting forward triggers "Next track" instead of "Play/Pause"

**Solution**:
```bash
# Run setup assistant again
sudo /usr/local/bin/phonie-gyro-setup

# Recalibrate orientation
# Make sure to tilt the box exactly in the specified directions
```

### 5.1. Setup Assistant Doesn't Start Automatically

**Symptom**: After installation, the setup assistant doesn't start automatically

**Solution**:
```bash
# Start setup assistant manually
sudo /usr/local/bin/phonie-gyro-setup
```

### 6. Service Running but MPD Not Responding

**Symptom**: Gestures are recognized but music is not controlled

**Solution**:
```bash
# Check MPD status
systemctl status mpd

# Start MPD if necessary
sudo systemctl start mpd

# Check MPD configuration
cat /etc/mpd.conf | grep -E "(music_directory|playlist_directory)"
```

### 7. Performance Issues

**Symptom**: High CPU load or delayed responses

**Solution**:
```bash
# Reduce loop frequency
# In /etc/phonie-gyro.conf:
# loop_hz = 15  # instead of 25

# Make filter more aggressive
# alpha = 0.1  # instead of 0.16
```

### 8. Corrupted Configuration File

**Symptom**: Service won't start or behaves strangely

**Solution**:
```bash
# Reset configuration
sudo rm /etc/phonie-gyro.conf

# Run setup assistant again
sudo /usr/local/bin/phonie-gyro-setup
```

### 9. MPU6050 Not Recognized

**Symptom**: i2cdetect shows no devices

**Solution**:
```bash
# Check I2C bus
sudo i2cdetect -y 1

# Expected output: 68 (MPU6050)
# If empty: check wiring

# Install I2C tools if necessary
sudo apt-get install i2c-tools
```

**Check Wiring**:
- VCC → Pin 1 (3.3V)
- GND → Pin 6 (GND)
- SCL → Pin 5 (GPIO3)
- SDA → Pin 3 (GPIO2)

### 10. Python Dependencies Missing

**Symptom**: "ModuleNotFoundError" or similar Python errors

**Solution**:
```bash
# Install dependencies
sudo apt-get update
sudo apt-get install python3-pip python3-smbus
sudo pip3 install adafruit-circuitpython-mpu6050

# Restart service
sudo systemctl restart phonie-gyro.service
```

## Debugging Tips

### 1. Analyze Logs

```bash
# View live logs
journalctl -u phonie-gyro -f

# Logs from last hour
journalctl -u phonie-gyro --since "1 hour ago"

# Installation logs
cat /var/log/phonie-gyro-install.log
```

### 2. Enable CSV Logging

```bash
# In /etc/phonie-gyro.conf:
[logging]
csv_path = /var/log/phonie-gyro-data.csv

# Restart service
sudo systemctl restart phonie-gyro.service

# Analyze data
tail -f /var/log/phonie-gyro-data.csv
```

### 3. Manual Test

```bash
# Stop service
sudo systemctl stop phonie-gyro.service

# Run script manually
sudo python3 /usr/local/bin/phonie-gyro.py

# Observe output
```

### 4. I2C Debugging

```bash
# Scan I2C bus
sudo i2cdetect -y 1

# Read I2C register (MPU6050)
sudo i2cget -y 1 0x68 0x75

# Expected output: 0x68 (WHO_AM_I register)
```

## Common Error Messages

### "Permission denied" on I2C
- **Cause**: User `pi` has no I2C permission
- **Solution**: `sudo usermod -a -G i2c pi` and reboot

### "Device or resource busy"
- **Cause**: I2C bus is used by another process
- **Solution**: Temporarily disable other I2C devices

### "No such file or directory: /dev/i2c-1"
- **Cause**: I2C interface not enabled
- **Solution**: `sudo raspi-config` → Enable I2C

### "ModuleNotFoundError: No module named 'smbus'"
- **Cause**: Python-SMBus not installed
- **Solution**: `sudo apt-get install python3-smbus`

## Support

If the above solutions don't help:

1. **Collect logs**:
   ```bash
   journalctl -u phonie-gyro --since "1 hour ago" > phonie-gyro-logs.txt
   ```

2. **Collect system info**:
   ```bash
   uname -a > system-info.txt
   cat /etc/os-release >> system-info.txt
   ```

3. **Create issue** on GitHub with:
   - Problem description
   - Log files
   - System information
   - Steps to reproduce

## Preventive Measures

- **Regular updates**: `sudo apt-get update && sudo apt-get upgrade`
- **Configuration backup**: Copy `/etc/phonie-gyro.conf` before changes
- **Monitoring**: Monitor logs regularly
- **Hardware check**: Check wiring when problems occur

---

## 🌐 Language / Sprache

- 🇺🇸 [English](troubleshooting.md) (current)
- 🇩🇪 [Deutsch](../de/troubleshooting.md)
