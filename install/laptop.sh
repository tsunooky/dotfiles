#!/bin/bash
set -euo pipefail

# tlp and tlp-rdw are installed by setup.sh
# Type=simple: ly only appears once every starting service is done, and TLP takes 0.7 s
sudo mkdir -p /etc/systemd/system/tlp.service.d
printf '[Service]\nType=simple\n' | sudo tee /etc/systemd/system/tlp.service.d/login.conf > /dev/null
sudo systemctl enable --now tlp.service

sudo systemctl mask systemd-rfkill.service systemd-rfkill.socket

# Touchpad settings, unless this PC already has its own
TOUCHPAD=/etc/X11/xorg.conf.d/90-touchpad.conf
[ -f "$TOUCHPAD" ] || sudo install -Dm644 "$(dirname "$0")/touchpad.conf" "$TOUCHPAD"

echo "Laptop optimizations applied."
