#!/bin/sh
# Runs xrandr around a bug of Xorg 26.1, which counts monitor positions twice and refuses some desktop sizes

size=$(xrandr --dryrun "$@" | awk '$1 == "screen" {print $3}')
fb=$(xrandr --current | awk -v size="${size:-0x0}" '
    BEGIN { split(size, fb, "x"); w = fb[1]; h = fb[2] }
    $1 == "Screen" { curw = $8 + 0; curh = $10 + 0 }
    match($0, /[0-9]+x[0-9]+\+[0-9]+\+[0-9]+/) {
        split(substr($0, RSTART, RLENGTH), geo, /[x+]/)
        if (geo[1] + 2 * geo[3] > needw) needw = geo[1] + 2 * geo[3]
        if (geo[2] + 2 * geo[4] > needh) needh = geo[2] + 2 * geo[4]
    }
    END {
        if (w <= curw && h <= curh) { print curw "x" curh; exit }
        if (needw < curw) needw = curw
        if (needh < curh) needh = curh
        print (w > needw ? w : needw) "x" (h > needh ? h : needh)
    }')

# Grow or keep the desktop first, shrink it afterwards if Xorg accepts
xrandr --fb "$fb" "$@" || exit 1
[ -z "$size" ] || [ "$size" = "$fb" ] || xrandr --fb "$size" 2> /dev/null || true
