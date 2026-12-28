#!/bin/bash
set -euo pipefail

if pacman -Qq i3lock-color &> /dev/null; then
    echo "i3lock-color is already installed."
elif command -v yay &> /dev/null; then
    # Remove standard i3lock if installed: yay --noconfirm cannot resolve the conflict non-interactively
    if pacman -Qq i3lock &>/dev/null; then
        echo "Removing conflicting standard i3lock package..."
        sudo pacman -Rdd --noconfirm i3lock
    fi

    echo "Installing i3lock-color from AUR..."
    # Same makepkg settings without LTO: shorter build
    CONF=$(mktemp)
    trap 'rm -f "$CONF"' EXIT
    cat /etc/makepkg.conf /etc/makepkg.conf.d/parallel.conf > "$CONF"
    echo 'OPTIONS+=(!lto)' >> "$CONF"
    yay -S --noconfirm --needed --answerdiff None --answerclean None --makepkgconf "$CONF" i3lock-color
else
    echo "Error: yay is missing, cannot install i3lock-color."
    exit 1
fi
