#!/bin/bash
set -euo pipefail

# Disable the other display managers, and getty on the TTY used by ly
for dm in gdm sddm lightdm lxdm; do
    if systemctl is-enabled "$dm.service" &>/dev/null; then
        echo "Disabling conflicting $dm.service..."
        sudo systemctl disable "$dm.service"
    fi
done
sudo systemctl disable getty@tty2.service

# Show the battery on laptops
BATTERY=$(ls /sys/class/power_supply/ | grep BAT | head -n 1 || true)
if [ -n "$BATTERY" ]; then
    echo "Laptop detected, setting Ly battery_id to $BATTERY..."
    sudo sed -i "s/^#*battery_id = .*/battery_id = $BATTERY/" /etc/ly/config.ini
fi

# Ly runs as root and executes commands read from this file: a user-writable
# config would let any user process become root.
sudo chown root:root /etc/ly/config.ini
sudo chmod 644 /etc/ly/config.ini

sudo systemctl enable ly@tty2.service
