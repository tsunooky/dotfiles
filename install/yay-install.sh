#!/bin/bash
set -euo pipefail

if command -v yay &> /dev/null; then
    echo "yay is already installed."
    exit 0
fi

TEMP_DIR=$(mktemp -d)
echo "Building yay in $TEMP_DIR..."

# Ensure cleanup on failure
trap 'rm -rf "$TEMP_DIR"' EXIT

git clone https://aur.archlinux.org/yay-bin.git "$TEMP_DIR/yay-bin"
cd "$TEMP_DIR/yay-bin"

# makepkg -s/-i run "sudo -k pacman", which ignores the cached sudo ticket and
# always re-prompts for the password. yay-bin has no build dependencies, so
# build only, then install the package ourselves (pacman -U pulls pacman/git).
makepkg --noconfirm --nodeps
sudo pacman -U --noconfirm --needed ./yay-bin-[0-9]*.pkg.tar.zst

yay -Y --sudoloop --devel --save

echo "yay installed successfully."
