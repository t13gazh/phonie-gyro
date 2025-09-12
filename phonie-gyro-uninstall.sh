#!/bin/bash

# Phonie-Gyro Uninstaller v1.0.0
# Gyroscope Control for Phoniebox
# Author: t13gazh
# Repository: https://github.com/t13gazh/phonie-gyro

set -e

# Configuration
VERSION="1.0.0"
LOG_FILE="/var/log/phonie-gyro-uninstall.log"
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
        T_welcome="Phonie-Gyro Uninstaller"
        T_version="Version"
        T_yes="Ja"
        T_no="Nein"
        T_continue="Weiter"
        T_cancel="Abbrechen"
        T_error="Fehler"
        T_success="Erfolg"
        T_warning="Warnung"
        T_info="Info"
    else
        T_welcome="Phonie-Gyro Uninstaller"
        T_version="Version"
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
        log_error "This script must be run as root. Use 'sudo'."
        exit 1
    fi
    log_success "Root privileges confirmed"
}

# Installation detection
check_installation() {
    local installed=false
    local files_found=()
    
    if [[ -f "$INSTALL_DIR/$SCRIPT_NAME" ]]; then
        installed=true
        files_found+=("$INSTALL_DIR/$SCRIPT_NAME")
    fi
    
    if [[ -f "$INSTALL_DIR/$SETUP_SCRIPT" ]]; then
        installed=true
        files_found+=("$INSTALL_DIR/$SETUP_SCRIPT")
    fi
    
    if [[ -f "$SERVICE_DIR/$SERVICE_NAME" ]]; then
        installed=true
        files_found+=("$SERVICE_DIR/$SERVICE_NAME")
    fi
    
    if [[ -f "$CONFIG_DIR/$CONFIG_FILE" ]]; then
        installed=true
        files_found+=("$CONFIG_DIR/$CONFIG_FILE")
    fi
    
    if [[ "$installed" == false ]]; then
        log_warning "No Phonie-Gyro installation found"
        exit 0
    fi
    
    echo "Found Phonie-Gyro installation:"
    for file in "${files_found[@]}"; do
        echo "  - $file"
    done
    echo
    
    return 0
}

# Service management
stop_service() {
    if systemctl is-active --quiet "$SERVICE_NAME"; then
        log_info "Stopping service..."
        systemctl stop "$SERVICE_NAME"
        log_success "Service stopped"
    fi
}

disable_service() {
    if systemctl is-enabled --quiet "$SERVICE_NAME"; then
        log_info "Disabling service..."
        systemctl disable "$SERVICE_NAME"
        log_success "Service disabled"
    fi
}

# File removal
remove_files() {
    local remove_config=false
    local remove_dependencies=false
    
    echo "What would you like to remove?"
    echo "1) Remove only program files (keep configuration)"
    echo "2) Remove program files and configuration"
    echo "3) Remove everything including dependencies"
    echo
    
    while true; do
        read -p "Choose option [1-3]: " choice
        case $choice in
            1) break;;
            2) remove_config=true; break;;
            3) remove_config=true; remove_dependencies=true; break;;
            *) echo "Please choose 1, 2, or 3";;
        esac
    done
    
    # Remove program files
    log_info "Removing program files..."
    
    if [[ -f "$INSTALL_DIR/$SCRIPT_NAME" ]]; then
        rm -f "$INSTALL_DIR/$SCRIPT_NAME"
        log_success "Removed $SCRIPT_NAME"
    fi
    
    if [[ -f "$INSTALL_DIR/$SETUP_SCRIPT" ]]; then
        rm -f "$INSTALL_DIR/$SETUP_SCRIPT"
        log_success "Removed $SETUP_SCRIPT"
    fi
    
    if [[ -f "$SERVICE_DIR/$SERVICE_NAME" ]]; then
        rm -f "$SERVICE_DIR/$SERVICE_NAME"
        log_success "Removed service file"
    fi
    
    # Remove configuration if requested
    if [[ "$remove_config" == true ]]; then
        if [[ -f "$CONFIG_DIR/$CONFIG_FILE" ]]; then
            rm -f "$CONFIG_DIR/$CONFIG_FILE"
            log_success "Removed configuration file"
        fi
    else
        log_info "Configuration file kept: $CONFIG_DIR/$CONFIG_FILE"
    fi
    
    # Remove dependencies if requested
    if [[ "$remove_dependencies" == true ]]; then
        log_info "Removing dependencies..."
        
        # Remove Python package
        pip3 uninstall -y adafruit-circuitpython-mpu6050 2>/dev/null || true
        
        # Note: We don't remove system packages as they might be used by other software
        log_info "System packages (i2c-tools, python3-pip, python3-smbus) kept as they might be used by other software"
    fi
    
    # Reload systemd
    systemctl daemon-reload
}

# I2C management
manage_i2c() {
    echo
    log_info "I2C Interface Management"
    echo "The I2C interface is currently enabled."
    echo "Options:"
    echo "1) Keep I2C enabled (recommended if you have other I2C devices)"
    echo "2) Disable I2C (only if you don't need it for other devices)"
    echo
    
    while true; do
        read -p "Choose option [1-2]: " choice
        case $choice in
            1) 
                log_info "I2C interface kept enabled"
                break
                ;;
            2) 
                if ask_yes_no "Are you sure you want to disable I2C? This will affect other I2C devices." "n"; then
                    log_info "Disabling I2C..."
                    raspi-config nonint do_i2c 1
                    log_success "I2C disabled"
                    REBOOT_REQUIRED=true
                else
                    log_info "I2C interface kept enabled"
                fi
                break
                ;;
            *) echo "Please choose 1 or 2";;
        esac
    done
}

# Main uninstallation process
main() {
    # Initialize logging
    echo "=== Phonie-Gyro Uninstallation Log ===" > "$LOG_FILE"
    log "Starting uninstallation process"
    
    # Detect language and load translations
    detect_language
    load_translations
    
    # Welcome message
    echo
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}  $T_welcome${NC}"
    echo -e "${BLUE}  $T_version $VERSION${NC}"
    echo -e "${BLUE}================================${NC}"
    echo
    
    # System checks
    check_root
    
    # Check for installation
    check_installation
    
    # Confirm uninstallation
    if ! ask_yes_no "Are you sure you want to uninstall Phonie-Gyro?" "n"; then
        log_info "Uninstallation cancelled by user"
        exit 0
    fi
    
    # Stop and disable service
    stop_service
    disable_service
    
    # Remove files
    remove_files
    
    # Manage I2C
    if grep -q "^dtparam=i2c_arm=on" /boot/config.txt; then
        manage_i2c
    fi
    
    # Reboot check
    if [[ "$REBOOT_REQUIRED" == true ]]; then
        echo
        log_warning "A reboot is required for the changes to take effect."
        if ask_yes_no "Reboot now?" "y"; then
            log_info "Rebooting system..."
            reboot
        else
            log_info "Please reboot manually when ready"
        fi
    fi
    
    # Final message
    echo
    log_success "Uninstallation complete!"
    echo
    echo "Phonie-Gyro has been successfully removed from your system."
    echo "Log file: $LOG_FILE"
}

# Error handling
trap 'log_error "Uninstallation failed at line $LINENO"; exit 1' ERR

# Run main function
main "$@"
