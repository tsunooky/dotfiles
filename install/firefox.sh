#!/bin/bash
set -euo pipefail

FAILED=false

if pacman -Qq python-pywalfox &> /dev/null; then
    echo "python-pywalfox is already installed."
elif command -v yay &> /dev/null; then
    yay -S --noconfirm --needed python-pywalfox || FAILED=true
else
    echo "Error: yay is not installed."
    FAILED=true
fi

if command -v pywalfox &> /dev/null; then
    sudo pywalfox install || FAILED=true
else
    echo "Error: pywalfox is not installed."
    FAILED=true
fi

POLICIES_DIR="/etc/firefox/policies"
sudo mkdir -p "$POLICIES_DIR"

echo "Configuring Firefox policies..."

sudo tee "$POLICIES_DIR/policies.json" > /dev/null <<EOF
{
  "policies": {
    "ExtensionSettings": {
      "pywalfox@frewacom.org": {
        "installation_mode": "normal_installed",
        "install_url": "https://addons.mozilla.org/firefox/downloads/latest/pywalfox@frewacom.org/latest.xpi"
      }
    }
  }
}
EOF

if [ "$FAILED" = true ]; then
    echo ""
    echo "################################################################"
    echo "WARNING: The automated installation encountered some issues."
    echo "Please install the Pywalfox extension manually from the"
    echo "official Firefox Add-ons store to ensure it works correctly."
    echo "################################################################"
    echo ""
    exit 1
fi
