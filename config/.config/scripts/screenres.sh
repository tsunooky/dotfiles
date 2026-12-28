#!/bin/sh
# Sets every monitor to its preferred resolution at its highest refresh rate

xrandr | awk '
    $2 ~ /^(connected|disconnected|unknown)$/ {
        out = ""
        on = match($0, /[0-9]+x[0-9]+\+[0-9]+\+[0-9]+/)
        split(substr($0, RSTART, RLENGTH), geo, /[x+]/)
        if ($2 == "disconnected" && on) off[$1]
        if ($2 != "connected") next
        out = outs[++n] = $1
        if (!on) new[out]
        else if (geo[1] + geo[3] > right) { right = geo[1] + geo[3]; last = out }
        next
    }
    out && $1 ~ /^[0-9]+x[0-9]+$/ {
        if (!(out in mode) || (/\+/ && !pref[out])) { mode[out] = $1; rate[out] = 0; pref[out] = /\+/ }
        for (i = 2; i <= NF; i++) {
            if ($i ~ /\*/) current[out] = $1 " " $i + 0
            if (mode[out] == $1 && $i + 0 > rate[out]) rate[out] = $i + 0
        }
    }
    END {
        if (n) for (out in off) print out, "off"
        for (i = 1; i <= n; i++) {
            out = outs[i]
            if (!(out in mode) || current[out] == mode[out] " " rate[out]) continue
            print out, mode[out], rate[out], (out in new && last) ? "--right-of " last : ""
            if (out in new) last = out
        }
    }' | while read -r out mode rate place; do
    if [ "$mode" = off ]; then
        ~/.config/scripts/xrandr.sh --output "$out" --off
    else
        ~/.config/scripts/xrandr.sh --output "$out" --mode "$mode" --rate "$rate" $place ||
            ~/.config/scripts/xrandr.sh --output "$out" --auto $place ||
            ~/.config/scripts/xrandr.sh --output "$out" --auto
    fi
done
