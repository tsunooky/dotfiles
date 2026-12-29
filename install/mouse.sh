#!/bin/bash
set -euo pipefail

# No mouse acceleration, unless this PC already has its own settings
MOUSE=/etc/X11/xorg.conf.d/90-mouse.conf
[ -f "$MOUSE" ] || sudo install -Dm644 "$(dirname "$0")/mouse.conf" "$MOUSE"
