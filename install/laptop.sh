#!/bin/bash
set -euo pipefail

echo "Installing Laptop tools..."

sudo pacman -S --noconfirm --needed tlp tlp-rdw
sudo systemctl enable --now tlp.service
sudo systemctl enable NetworkManager-dispatcher.service

sudo systemctl mask systemd-rfkill.service systemd-rfkill.socket

sudo pacman -S --noconfirm --needed acpid
sudo systemctl enable --now acpid.service

# Touchpad settings, unless this PC already has its own
TOUCHPAD=/etc/X11/xorg.conf.d/90-touchpad.conf
[ -f "$TOUCHPAD" ] || sudo install -Dm644 "$(dirname "$0")/touchpad.conf" "$TOUCHPAD"

echo "Laptop optimizations applied."
