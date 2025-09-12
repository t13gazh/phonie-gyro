# Repository Structure

```
phonie-gyro/
├── README.md                          # Main documentation
├── LICENSE                            # MIT License
├── .gitignore                         # Git ignore file
├── phonie-gyro-install.sh             # Installation script
├── phonie-gyro-uninstall.sh           # Uninstallation script
├── src/                               # Source code directory
│   ├── phonie-gyro.py                 # Main daemon (MPU6050 → MPD)
│   ├── phonie-gyro-setup              # Setup assistant
│   ├── phonie-gyro.conf               # Default configuration
│   └── phonie-gyro.service            # Systemd service file
├── translations/                      # Multilingual translations
│   ├── de.json                        # German translations
│   └── en.json                        # English translations
└── docs/                              # Documentation
    ├── de/                            # German documentation
    │   ├── README.md
    │   ├── hardware-setup.md
    │   ├── troubleshooting.md
    │   └── repository-structure.md
    └── en/                            # English documentation
        ├── README.md
        ├── hardware-setup.md
        ├── troubleshooting.md
        └── repository-structure.md
```

## File Descriptions

### Root Directory
- **`README.md`**: Main documentation with installation guide and features
- **`LICENSE`**: MIT License
- **`.gitignore`**: Git ignore file for Python projects
- **`phonie-gyro-install.sh`**: One-liner installation script
- **`phonie-gyro-uninstall.sh`**: One-liner uninstallation script

### src/ (Source Code)
- **`phonie-gyro.py`**: Main daemon, reads MPU6050 data and controls MPD
- **`phonie-gyro-setup`**: Multilingual setup assistant for calibration
- **`phonie-gyro.conf`**: Default configuration file
- **`phonie-gyro.service`**: Systemd service file

### translations/ (Translations)
- **`de.json`**: German translations for installer and setup
- **`en.json`**: English translations for installer and setup

### docs/ (Documentation)
- **`de/`**: German documentation
  - **`README.md`**: Main documentation in German
  - **`hardware-setup.md`**: Hardware setup guide in German
  - **`troubleshooting.md`**: Troubleshooting guide in German
  - **`repository-structure.md`**: Repository structure in German
- **`en/`**: English documentation
  - **`README.md`**: Main documentation in English
  - **`hardware-setup.md`**: Hardware setup guide in English
  - **`troubleshooting.md`**: Troubleshooting guide in English
  - **`repository-structure.md`**: Repository structure in English

## Installation

The repository is used via installation scripts:

```bash
# Automatic installation (non-interactive)
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-install.sh | sudo bash

# Interactive installation
sudo ./phonie-gyro-install.sh

# Uninstallation
curl -sSL https://raw.githubusercontent.com/t13gazh/phonie-gyro/main/phonie-gyro-uninstall.sh | sudo bash
```

**After installation**:
```bash
# Start setup assistant manually (for automatic installation)
sudo /usr/local/bin/phonie-gyro-setup
```

## Development

For development:

1. Clone repository
2. Make changes in appropriate files
3. Run tests
4. Create pull request

## Versioning

The project uses Semantic Versioning (SemVer):
- **MAJOR**: Breaking Changes
- **MINOR**: New features (backward compatible)
- **PATCH**: Bug fixes (backward compatible)

Current version: **1.1.0**

## Multilingual Support

Documentation is available in two languages:
- **German** (`docs/de/`): Complete documentation in German
- **English** (`docs/en/`): Complete documentation in English

Each language version contains:
- README.md with project overview
- Hardware setup guide
- Troubleshooting guide
- Repository structure

## Navigation

Language switching is done via links at the end of each documentation page:
- 🇺🇸 [English](README.md) (current)
- 🇩🇪 [Deutsch](../de/README.md)

---

## 🌐 Language / Sprache

- 🇺🇸 [English](repository-structure.md) (current)
- 🇩🇪 [Deutsch](../de/repository-structure.md)
