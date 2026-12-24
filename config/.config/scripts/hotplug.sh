#!/bin/bash
# Extends the desktop to a newly plugged monitor, then asks where to put it

monitors() { xrandr --current | awk '$2 == "connected" {print $1}' | sort; }

refresh() {
    ~/.fehbg
    killall -q polybar
    ~/.config/scripts/launch_polybar.sh
}

old=$(monitors)
i3-msg -t subscribe -m '["output"]' | while read -r _; do
    now=$(monitors)
    [ "$now" = "$old" ] && continue
    new=$(comm -13 <(echo "$old") <(echo "$now") | head -n 1)
    old=$now

    main=$(xrandr --current | awk -v new="$new" '$2 == "connected" && $1 != new && /[0-9]\+[0-9]/ {print $1, ($3 == "primary") ? $4 : $3; exit}')
    ~/.config/scripts/screenres.sh
    refresh
    [ -z "$new" ] || [ -z "$main" ] && continue

    while pgrep -x i3lock > /dev/null; do sleep 1; done
    case $(printf 'Right\nLeft\nAbove\nMirror' | rofi -dmenu -dpi 1 -p "$new") in
        Left) xrandr --output "$new" --left-of "${main% *}" ;;
        Above) xrandr --output "$new" --above "${main% *}" ;;
        Mirror) size=${main#* }; xrandr --output "$new" --same-as "${main% *}" --scale-from "${size%%+*}" ;;
        *) continue ;;
    esac
    refresh
done
