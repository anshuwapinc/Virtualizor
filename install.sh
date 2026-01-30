#!/usr/bin/env bash

# Virtualizor Installer
# Modernized and Refactored

set -o pipefail

# Configuration
FILEREPO="https://raw.githubusercontent.com/janovas/Virtualizor/master"
LOG="/root/virtualizor.log"
EMPS_PATH="/usr/local/emps"
VIRT_PATH="/usr/local/virtualizor"

# Functions
log_msg() {
    local msg="$1"
    echo "$msg"
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $msg" >> "$LOG"
}

error_exit() {
    log_msg "ERROR: $1"
    exit 1
}

# Clear screen
clear

# Disable SELinux temporarily if possible
if command -v setenforce &>/dev/null; then
    setenforce 0 &>/dev/null
fi

log_msg "-----------------------------------------------"
log_msg " Welcome to Softaculous Virtualizor Installer"
log_msg "-----------------------------------------------"

# Detect Architecture
ARCH=$(uname -m)
if [[ "$ARCH" == "x86_64" ]]; then
    ARCH_VAL=64
else
    ARCH_VAL=32
fi

# Detect OS
if [[ -d /etc/pve ]]; then
    OS_ID="proxmox"
    OS_VER=$(cat /etc/debian_version 2>/dev/null)
elif [[ -f /etc/os-release ]]; then
    . /etc/os-release
    OS_ID=$ID
    OS_VER=$VERSION_ID
elif [[ -f /etc/redhat-release ]]; then
    OS_ID="centos" # Assume centos-like
else
    OS_ID=$(uname -s | tr '[:upper:]' '[:lower:]')
fi

log_msg "Detected OS: $OS_ID $OS_VER"

# Basic checks
if [[ -d /usr/local/webuzo ]]; then
    error_exit "Server has Webuzo installed. Virtualizor cannot be installed."
fi

if [[ -d "$VIRT_PATH" ]]; then
    echo "An existing installation of Virtualizor has been detected!"
    echo "Continuing will result in data loss."
    read -p "Do you want to continue? [y/N]: " over_ride_install
    if [[ ! "$over_ride_install" =~ ^[Yy]$ ]]; then
        log_msg "Exiting Installer"
        exit 0
    fi
fi

# Install dependencies based on OS
case "$OS_ID" in
    ubuntu|debian|proxmox)
        log_msg "1) Installing Libraries and Dependencies for $OS_ID"
        apt-get update -y >> "$LOG" 2>&1
        if [[ "$OS_ID" == "proxmox" ]]; then
            apt-get install -y kpartx gcc openssl unzip make e2fsprogs gperf genisoimage flex bison pkg-config libpcre3-dev libreadline-dev libxml2-dev ocaml libselinux1-dev libsepol1-dev libfuse-dev libyajl-dev libmagic-dev wget curl >> "$LOG" 2>&1
        else
            apt-get install -y kpartx gcc openssl unzip sendmail make cron fuse e2fsprogs wget curl >> "$LOG" 2>&1
        fi
        ;;
    centos|rhel|almalinux|rocky)
        log_msg "1) Installing Libraries and Dependencies for $OS_ID"
        # Enable repo for CentOS
        if [[ -f /usr/bin/yum ]]; then
            wget http://mirror.softaculous.com/virtualizor/virtualizor.repo -O /etc/yum.repos.d/virtualizor.repo >> "$LOG" 2>&1
            wget http://mirror.softaculous.com/virtualizor/extra/virtualizor-extra.repo -O /etc/yum.repos.d/virtualizor-extra.repo >> "$LOG" 2>&1
            yum -y install e4fsprogs sendmail gcc gcc-c++ openssl unzip apr make vixie-cron crontabs fuse kpartx iputils wget curl >> "$LOG" 2>&1
        else
            error_exit "YUM/DNF not found."
        fi
        ;;
    *)
        log_msg "Warning: Unsupported or undetected OS ($OS_ID). Attempting to continue..."
        ;;
esac

# Install EMPS (PHP, MySQL, Nginx stack for Virtualizor)
log_msg "2) Installing PHP, MySQL and Web Server (EMPS)"

# Stop and cleanup existing EMPS
if [[ -d "$EMPS_PATH" ]]; then
    [[ -f "$EMPS_PATH/bin/mysqlctl" ]] && "$EMPS_PATH/bin/mysqlctl" stop >> "$LOG" 2>&1
    [[ -f "$EMPS_PATH/bin/nginxctl" ]] && "$EMPS_PATH/bin/nginxctl" stop >> "$LOG" 2>&1
    [[ -f "$EMPS_PATH/bin/fpmctl" ]] && "$EMPS_PATH/bin/fpmctl" stop >> "$LOG" 2>&1
    rm -rf "$EMPS_PATH" >> "$LOG" 2>&1
fi

mkdir -p "$EMPS_PATH" "$VIRT_PATH" >> "$LOG" 2>&1

wget -N -O "$VIRT_PATH/EMPS.tar.gz" "http://files.softaculous.com/emps.php?arch=$ARCH_VAL" >> "$LOG" 2>&1 || error_exit "Failed to download EMPS"
tar -xvzf "$VIRT_PATH/EMPS.tar.gz" -C "$EMPS_PATH" >> "$LOG" 2>&1
rm -f "$VIRT_PATH/EMPS.tar.gz"

# Download and run Virtualizor Installer
log_msg "3) Downloading and Installing Virtualizor"
wget -O "$VIRT_PATH/install.php" "$FILEREPO/install.inc" >> "$LOG" 2>&1 || error_exit "Failed to download installer"

# Run the PHP installer
"$EMPS_PATH/bin/php" -d zend_extension="$EMPS_PATH/lib/php/ioncube_loader_lin_5.3.so" "$VIRT_PATH/install.php" "$@"
installer_ret=$?

rm -f "$VIRT_PATH/install.php"

if [[ "$installer_ret" != "8" ]]; then
    error_exit "Virtualizor installation failed with code $installer_ret. Check $LOG"
fi

# Start services
log_msg "Starting Virtualizor Services"
if [[ -f /etc/init.d/virtualizor ]]; then
    /etc/init.d/virtualizor restart >> "$LOG" 2>&1
fi

# Get IP
ip=$(curl -s http://softaculous.com/ip.php || wget -qO- http://softaculous.com/ip.php)

log_msg "-------------------------------------"
log_msg " Installation Completed "
log_msg "-------------------------------------"
log_msg "Congratulations, Virtualizor has been successfully installed"

# Show API details
"$EMPS_PATH/bin/php" -r 'define("VIRTUALIZOR", 1); include("/usr/local/virtualizor/universal.php"); echo "API KEY : ".$globals["key"]."\nAPI Password : ".$globals["pass"]."\n";'

log_msg "Admin Panel URL: https://$ip:4085/ or http://$ip:4084/"

read -p "Do you want to reboot now? [y/N]: " rebBOOT
if [[ "$rebBOOT" =~ ^[Yy]$ ]]; then
    log_msg "System is restarting..."
    reboot
fi

log_msg "Thank you for choosing Virtualizor!"
