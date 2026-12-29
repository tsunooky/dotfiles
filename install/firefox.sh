#!/bin/bash
set -euo pipefail

FAILED=false

pacman -Qq python-pywalfox &> /dev/null || yay -S --noconfirm --needed python-pywalfox || FAILED=true
sudo pywalfox install || FAILED=true

echo "Configuring Firefox policies..."
sudo mkdir -p /etc/firefox/policies
# Added to the existing policies, if any
sudo python - "$(dirname "$0")/firefox-policies.json" <<'EOF'
import json, os, sys
path = "/etc/firefox/policies/policies.json"

def merge(old, new):
    for key, value in new.items():
        if isinstance(value, dict) and isinstance(old.get(key), dict):
            merge(old[key], value)
        else:
            old[key] = value

data = json.load(open(path)) if os.path.exists(path) else {}
merge(data.setdefault("policies", {}), json.load(open(sys.argv[1])))
json.dump(data, open(path, "w"), indent=2)
EOF

[ "$FAILED" = false ]
