#!/bin/bash

# ==============================================================================
# Wallpaper Download & Setup Script (Follows epidots pattern)
# ==============================================================================

set -euo pipefail

REPO_WALLPAPER="https://github.com/tsunooky/epidots-wallpapers.git"
WALLPAPERS_DIR="$HOME/.wallpapers"

echo "--- Downloading Default Wallpapers from epidots-wallpapers ---"

# Ensure git is available (should be installed by main setup, but safety first)
if ! command -v git &> /dev/null; then
    echo "Error: git is not installed. Cannot download wallpapers."
    exit 1
fi

# Missing, or holding only the default.jpg shipped with the configs: not downloaded yet
if [[ "$(ls -A "$WALLPAPERS_DIR" 2>/dev/null)" =~ ^(default\.jpg)?$ ]]; then
    echo "Cloning wallpapers into $WALLPAPERS_DIR..."
    rm -rf "$WALLPAPERS_DIR.tmp"
    if git clone "$REPO_WALLPAPER" "$WALLPAPERS_DIR.tmp"; then
        # Removing .git to keep it as a simple directory, following epidots convention
        rm -rf "$WALLPAPERS_DIR.tmp/.git" "$WALLPAPERS_DIR"
        mv "$WALLPAPERS_DIR.tmp" "$WALLPAPERS_DIR"
        echo "Wallpapers successfully downloaded."
    else
        echo "Failed to clone wallpapers repository."
        exit 1
    fi
else
    echo "Wallpapers directory already exists ($WALLPAPERS_DIR). Skipping download to avoid overwrite."
fi

echo "--- Wallpaper Setup Complete! ---"
