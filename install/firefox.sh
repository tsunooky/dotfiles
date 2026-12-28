#!/bin/bash
set -euo pipefail

FAILED=false

pacman -Qq python-pywalfox &> /dev/null || yay -S --noconfirm --needed python-pywalfox || FAILED=true
sudo pywalfox install || FAILED=true

echo "Configuring Firefox policies..."
sudo mkdir -p /etc/firefox/policies
# Added to the existing policies, if any
sudo python - <<'EOF'
import json, os
path = "/etc/firefox/policies/policies.json"
data = json.load(open(path)) if os.path.exists(path) else {}
data.setdefault("policies", {}).setdefault("ExtensionSettings", {})["pywalfox@frewacom.org"] = {
    "installation_mode": "normal_installed",
    "install_url": "https://addons.mozilla.org/firefox/downloads/latest/pywalfox@frewacom.org/latest.xpi",
}
json.dump(data, open(path, "w"), indent=2)
EOF

[ "$FAILED" = false ]
