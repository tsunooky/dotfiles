#!/bin/bash
# Starts one bar per monitor, with a text size that fits its resolution

exec 9> "${XDG_RUNTIME_DIR:-/tmp}/polybar.lock"
flock 9
for _ in {1..30}; do killall -q polybar || break; sleep 0.1; done

polybar -m | awk '{
    sub(/:$/, "", $1); split($2, size, /[x+]/)
    w = size[1]; h = size[2]
    if (h > w) { w = size[2]; h = size[1] }
    if (h * 16 / 9 < w) w = h * 16 / 9
    print $1, (w >= 3000) ? 192 : (w >= 2500) ? 132 : (w >= 2100) ? 120 : 96
}' | while read -r name dpi; do
    MONITOR=$name DPI=$dpi polybar --reload main 9>&- &
done
