#!/bin/bash

# Phonie-Gyro Installer v1.2.0
# Gyroscope Control for Phoniebox
# Author: t13gazh
# Repository: https://github.com/t13gazh/phonie-gyro

set -e

# Configuration
VERSION="1.2.0"
BRANCH="${PHONIE_GYRO_BRANCH:-feat/shake}"
REPO_URL="https://raw.githubusercontent.com/t13gazh/phonie-gyro/$BRANCH"
LOG_FILE="/var/log/phonie-gyro-install.log"
INSTALL_DIR="/usr/local/bin"
SERVICE_DIR="/etc/systemd/system"
CONFIG_DIR="/etc"
SERVICE_NAME="phonie-gyro.service"
SCRIPT_NAME="phonie-gyro.py"
SETUP_SCRIPT="phonie-gyro-setup"
CONFIG_FILE="phonie-gyro.conf"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Language detection and translation loading
detect_language() {
    local lang=$(locale | grep LANG= | cut -d= -f2 | cut -d_ -f1)
    if [[ "$lang" == "de" ]]; then
        LANGUAGE="de"
    else
        LANGUAGE="en"
    fi
}

load_translations() {
    # Embedded translations to avoid dependency on external files
    if [[ "$LANGUAGE" == "de" ]]; then
        T_welcome="Phonie-Gyro Installer v1.2.0"
        T_welcome_subtitle="Gyroskop-Steuerung für Phoniebox (Branch: $BRANCH)"
        T_checking_root="Prüfe Root-Rechte..."
        T_root_required="Dieses Script muss als Root ausgeführt werden. Verwende 'sudo'."
        T_checking_system="Prüfe System..."
        T_system_ok="✓ Raspberry Pi OS erkannt"
        T_system_not_supported="❌ Nicht unterstütztes System. Benötigt: Raspberry Pi OS"
        T_checking_existing="Prüfe bestehende Installation..."
        T_existing_found="Bestehende Installation gefunden:"
        T_version_installed="Installierte Version:"
        T_version_available="Verfügbare Version:"
        T_update_question="Möchtest du aktualisieren?"
        T_force_install_question="Möchtest du die Installation überschreiben (Force-Install)?"
        T_backup_config="Konfiguration wird gesichert..."
        T_installing_dependencies="Installiere Abhängigkeiten..."
        T_dependencies_system="System-Pakete:"
        T_dependencies_python="Python-Pakete:"
        T_i2c_check="Prüfe I2C-Interface..."
        T_i2c_not_enabled="I2C ist nicht aktiviert"
        T_i2c_warning="WARNUNG: I2C-Aktivierung kann folgende Auswirkungen haben:"
        T_i2c_warning_gpio3="• GPIO3 (Pin 5) kann nicht mehr zum Aufwecken verwendet werden"
        T_i2c_warning_gpio2="• GPIO2 (Pin 3) kann mit anderen I2C-Geräten kollidieren"
        T_i2c_warning_pullup="• Externe Geräte können I2C-Signale beeinflussen"
        T_i2c_enable_question="I2C aktivieren?"
        T_i2c_enabling="Aktiviere I2C..."
        T_i2c_enabled="✓ I2C aktiviert"
        T_installing_files="Installiere Dateien..."
        T_service_config="Konfiguriere Service..."
        T_service_enable_question="Service automatisch starten?"
        T_service_enabled="✓ Service aktiviert"
        T_reboot_required="Ein Neustart ist erforderlich für die Änderungen."
        T_reboot_question="Jetzt neustarten?"
        T_setup_starting="Starte Einrichtungsassistent..."
        T_installation_complete="Installation abgeschlossen!"
        T_installation_failed="Installation fehlgeschlagen. Siehe Log:"
        T_log_location="Log-Datei:"
        T_yes="Ja"
        T_no="Nein"
        T_continue="Weiter"
        T_cancel="Abbrechen"
        T_error="Fehler"
        T_success="Erfolg"
        T_warning="Warnung"
        T_info="Info"
    else
        T_welcome="Phonie-Gyro Installer v1.2.0"
        T_welcome_subtitle="Gyroscope Control for Phoniebox (Branch: $BRANCH)"
        T_checking_root="Checking root privileges..."
        T_root_required="This script must be run as root. Use 'sudo'."
        T_checking_system="Checking system..."
        T_system_ok="✓ Raspberry Pi OS detected"
        T_system_not_supported="❌ Unsupported system. Requires: Raspberry Pi OS"
        T_checking_existing="Checking existing installation..."
        T_existing_found="Existing installation found:"
        T_version_installed="Installed version:"
        T_version_available="Available version:"
        T_update_question="Do you want to update?"
        T_force_install_question="Do you want to overwrite the installation (Force-Install)?"
        T_backup_config="Backing up configuration..."
        T_installing_dependencies="Installing dependencies..."
        T_dependencies_system="System packages:"
        T_dependencies_python="Python packages:"
        T_i2c_check="Checking I2C interface..."
        T_i2c_not_enabled="I2C is not enabled"
        T_i2c_warning="WARNING: I2C activation may have the following effects:"
        T_i2c_warning_gpio3="• GPIO3 (Pin 5) cannot be used for wake-up anymore"
        T_i2c_warning_gpio2="• GPIO2 (Pin 3) may conflict with other I2C devices"
        T_i2c_warning_pullup="• External devices may affect I2C signals"
        T_i2c_enable_question="Enable I2C?"
        T_i2c_enabling="Enabling I2C..."
        T_i2c_enabled="✓ I2C enabled"
        T_installing_files="Installing files..."
        T_service_config="Configuring service..."
        T_service_enable_question="Start service automatically?"
        T_service_enabled="✓ Service enabled"
        T_reboot_required="A reboot is required for the changes to take effect."
        T_reboot_question="Reboot now?"
        T_setup_starting="Starting setup assistant..."
        T_installation_complete="Installation complete!"
        T_installation_failed="Installation failed. See log:"
        T_log_location="Log file:"
        T_yes="Yes"
        T_no="No"
        T_continue="Continue"
        T_cancel="Cancel"
        T_error="Error"
        T_success="Success"
        T_warning="Warning"
        T_info="Info"
    fi
}

# Logging functions
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1" | tee -a "$LOG_FILE"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"
}

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1" | tee -a "$LOG_FILE"
}

# User input functions
ask_yes_no() {
    local prompt="$1"
    local default="${2:-n}"
    local response
    
    while true; do
        if [[ "$default" == "y" ]]; then
            read -p "$prompt [Y/n]: " response
        else
            read -p "$prompt [y/N]: " response
        fi
        
        response=${response:-$default}
        case $response in
            [Yy]* ) return 0;;
            [Nn]* ) return 1;;
            * ) echo "Please answer yes or no.";;
        esac
    done
}

# System checks
check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "$T_root_required"
        exit 1
    fi
    log_success "Root privileges confirmed"
}

check_system() {
    log_info "$T_checking_system"
    
    if [[ ! -f /etc/os-release ]]; then
        log_error "$T_system_not_supported"
        exit 1
    fi
    
    source /etc/os-release
    if [[ "$ID" != "raspbian" && "$ID" != "debian" ]]; then
        log_error "$T_system_not_supported"
        exit 1
    fi
    
    log_success "$T_system_ok"
}

# Installation management
check_existing_installation() {
    log_info "$T_checking_existing"
    
    local installed_version=""
    local config_exists=false
    local service_exists=false
    
    if [[ -f "$INSTALL_DIR/$SCRIPT_NAME" ]]; then
        # Try to extract version from script
        installed_version=$(grep -o 'VERSION="[^"]*"' "$INSTALL_DIR/$SCRIPT_NAME" 2>/dev/null | cut -d'"' -f2 || echo "unknown")
        service_exists=true
    fi
    
    if [[ -f "$CONFIG_DIR/$CONFIG_FILE" ]]; then
        config_exists=true
    fi
    
    if [[ "$service_exists" == true || "$config_exists" == true ]]; then
        echo
        log_warning "$T_existing_found"
        echo "  $T_version_installed: $installed_version"
        echo "  $T_version_available: $VERSION"
        echo
        
        if ask_yes_no "$T_update_question" "y"; then
            return 0  # Continue with update
        else
            if ask_yes_no "$T_force_install_question" "n"; then
                return 0  # Continue with force install
            else
                log_info "Installation cancelled by user"
                exit 0
            fi
        fi
    fi
    
    return 0  # No existing installation
}

backup_existing_config() {
    if [[ -f "$CONFIG_DIR/$CONFIG_FILE" ]]; then
        log_info "$T_backup_config"
        cp "$CONFIG_DIR/$CONFIG_FILE" "$CONFIG_DIR/$CONFIG_FILE.backup.$(date +%Y%m%d_%H%M%S)"
    fi
}

# Dependency installation
install_dependencies() {
    log_info "$T_installing_dependencies"
    
    echo "$T_dependencies_system:"
    echo "  - i2c-tools"
    echo "  - python3-pip"
    echo "  - python3-smbus"
    echo
    echo "$T_dependencies_python:"
    echo "  - adafruit-circuitpython-mpu6050"
    echo
    
    if ! ask_yes_no "Install these dependencies?" "y"; then
        log_error "Dependency installation cancelled"
        exit 1
    fi
    
    # Update package list
    apt-get update
    
    # Install system packages
    apt-get install -y i2c-tools python3-pip python3-smbus
    
    # Install Python package
    pip3 install adafruit-circuitpython-mpu6050
    
    log_success "Dependencies installed successfully"
}

# I2C management
check_i2c() {
    log_info "$T_i2c_check"
    
    if ! grep -q "^dtparam=i2c_arm=on" /boot/config.txt; then
        log_warning "$T_i2c_not_enabled"
        return 1
    fi
    
    log_success "I2C is already enabled"
    return 0
}

enable_i2c() {
    log_warning "$T_i2c_warning"
    echo "  $T_i2c_warning_gpio3"
    echo "  $T_i2c_warning_gpio2"
    echo "  $T_i2c_warning_pullup"
    echo
    
    if ! ask_yes_no "$T_i2c_enable_question" "y"; then
        log_error "I2C activation required for MPU6050"
        exit 1
    fi
    
    log_info "$T_i2c_enabling"
    
    # Enable I2C using raspi-config
    raspi-config nonint do_i2c 0
    
    # Also ensure it's in config.txt
    if ! grep -q "^dtparam=i2c_arm=on" /boot/config.txt; then
        echo "dtparam=i2c_arm=on" >> /boot/config.txt
    fi
    
    log_success "$T_i2c_enabled"
    REBOOT_REQUIRED=true
}

# File installation
install_files() {
    log_info "$T_installing_files"
    
    # Create temporary directory
    local temp_dir=$(mktemp -d)
    cd "$temp_dir"
    
    # Download files
    wget -q "$REPO_URL/src/$SCRIPT_NAME"
    wget -q "$REPO_URL/src/$SETUP_SCRIPT"
    wget -q "$REPO_URL/src/$CONFIG_FILE"
    wget -q "$REPO_URL/src/$SERVICE_NAME"
    wget -q "$REPO_URL/src/test-shake.py"
    
    # Make scripts executable
    chmod +x "$SCRIPT_NAME" "$SETUP_SCRIPT"
    chmod +x "test-shake.py"
    
    # Install files
    cp "$SCRIPT_NAME" "$INSTALL_DIR/"
    cp "$SETUP_SCRIPT" "$INSTALL_DIR/"
    cp "$CONFIG_FILE" "$CONFIG_DIR/"
    cp "$SERVICE_NAME" "$SERVICE_DIR/"
    cp "test-shake.py" "$INSTALL_DIR/"
    
    # Cleanup
    cd /
    rm -rf "$temp_dir"
    
    log_success "Files installed successfully"
}

# Service management
configure_service() {
    log_info "$T_service_config"
    
    # Reload systemd
    systemctl daemon-reload
    
    # Enable service
    systemctl enable "$SERVICE_NAME"
    
    if ask_yes_no "$T_service_enable_question" "y"; then
        systemctl start "$SERVICE_NAME"
        log_success "$T_service_enabled"
    else
        log_info "Service installed but not started"
    fi
}

# Main installation process
main() {
    # Initialize logging
    echo "=== Phonie-Gyro Installation Log ===" > "$LOG_FILE"
    log "Starting installation process"
    
    # Detect language and load translations
    detect_language
    load_translations
    
    # Welcome message
    echo
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}  $T_welcome${NC}"
    echo -e "${BLUE}  $T_welcome_subtitle${NC}"
    echo -e "${BLUE}================================${NC}"
    echo
    
    # System checks
    check_root
    check_system
    
    # Check for existing installation
    check_existing_installation
    
    # Backup existing config if present
    backup_existing_config
    
    # Install dependencies
    install_dependencies
    
    # Check and enable I2C
    if ! check_i2c; then
        enable_i2c
    fi
    
    # Install files
    install_files
    
    # Configure service
    configure_service
    
    # Reboot check
    if [[ "$REBOOT_REQUIRED" == true ]]; then
        echo
        log_warning "$T_reboot_required"
        if ask_yes_no "$T_reboot_question" "y"; then
            log_info "Rebooting system..."
            reboot
        else
            log_info "Please reboot manually when ready"
        fi
    fi
    
    # Start setup assistant (only if running interactively)
    echo
    log_info "$T_setup_starting"
    if [[ -f "$INSTALL_DIR/$SETUP_SCRIPT" ]]; then
        if [[ -t 0 ]]; then
            # Interactive mode - run setup assistant
            "$INSTALL_DIR/$SETUP_SCRIPT"
        else
            # Non-interactive mode - skip setup assistant
            log_info "Non-interactive mode: Setup assistant skipped"
            echo "Run manually: sudo $INSTALL_DIR/$SETUP_SCRIPT"
        fi
    else
        log_warning "Setup script not found, skipping automatic setup"
    fi
    
    # Final message
    echo
    log_success "$T_installation_complete"
    echo
    echo "Next steps:"
    echo "1. Run setup assistant: sudo $INSTALL_DIR/$SETUP_SCRIPT"
    echo "2. Test shake detection: sudo $INSTALL_DIR/test-shake.py"
    echo "3. Monitor service: journalctl -u phonie-gyro -f"
    echo
    echo "$T_log_location: $LOG_FILE"
}

# Error handling
trap 'log_error "Installation failed at line $LINENO"; exit 1' ERR

# Run main function
main "$@"
