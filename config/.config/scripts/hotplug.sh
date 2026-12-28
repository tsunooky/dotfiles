#!/bin/bash
# Extends the desktop to a newly plugged monitor, then asks where to put it

# One line per monitor with its modes, to notice another monitor on the same port
monitors() {
    xrandr --current | awk '
        /^[^ ]/ { if (line) print line; line = ($2 == "connected") ? $1 : ""; next }
        line { gsub(/[*+]/, ""); $1 = $1; line = line " " $0 }
        END { if (line) print line }' | sort
}

refresh() {
    killall -q -USR1 picom # Else it can freeze on a black screen
    ~/.fehbg
    ~/.config/scripts/launch_polybar.sh
}

# Puts a monitor on the left or above all the others: shift_all <monitor> <Left|Above>
shift_all() {
    ~/.config/scripts/xrandr.sh $(xrandr --current | awk -v new="$1" -v side="$2" '
        $2 == "connected" && match($0, /[0-9]+x[0-9]+\+[0-9]+\+[0-9]+/) { geo[$1] = substr($0, RSTART, RLENGTH) }
        END {
            split(geo[new], size, /[x+]/)
            for (out in geo) {
                split(geo[out], pos, /[x+]/)
                x = pos[3] + (side == "Left" ? size[1] : 0)
                y = pos[4] + (side == "Above" ? size[2] : 0)
                print "--output", out, "--pos", (out == new) ? "0x0" : x "x" y
            }
        }')
}

# place <new monitor> <main monitor> <size of the main monitor>
place() {
    while pgrep -x i3lock > /dev/null; do sleep 1; done
    case $(printf 'Right\nLeft\nAbove\nMirror\n' | rofi -dmenu -sync -dpi 1 -no-show-icons -l 4 -p "Place $1 ") in
        Left) shift_all "$1" Left ;;
        Above) shift_all "$1" Above ;;
        Mirror) ~/.config/scripts/xrandr.sh --output "$1" --same-as "$2" --scale-from "$3" ;;
        *) return ;;
    esac
    refresh
}

old=$(monitors)
i3-msg -t subscribe -m '["output"]' | while read -r _; do
    now=$(monitors)
    [ "$now" = "$old" ] && continue
    new=$(comm -13 <(echo "$old") <(echo "$now") | head -n 1 | cut -d ' ' -f 1)
    swapped=$(grep "^$new " <<< "$old")
    old=$now

    # Close the previous menu, its monitor may be gone
    [ -n "$menu" ] && kill "$menu" 2> /dev/null
    pkill -f 'rofi .*-p Place'

    main=$(xrandr --current | awk -v new="$new" '$2 == "connected" && $1 != new && match($0, /[0-9]+x[0-9]+\+/) {print $1, substr($0, RSTART, RLENGTH - 1); exit}')
    [ -n "$new" ] && [ -n "$main" ] && [ -n "$swapped" ] && ~/.config/scripts/xrandr.sh --output "$new" --off
    ~/.config/scripts/screenres.sh
    refresh
    [ -z "$new" ] || [ -z "$main" ] && continue
    place "$new" $main &
    menu=$!
done
