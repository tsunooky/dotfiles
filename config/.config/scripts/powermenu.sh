#!/bin/sh

theme="$HOME/.config/rofi/powermenu.rasi"

uptime="$(uptime -p | sed -e 's/up //g')"
host=" $USER"

shutdown='  Shutdown'
reboot='  Reboot'
lock='  Lock'
suspend='  Suspend'
logout='  Logout'
yes='  Yes'
no='  No'

rofi_cmd() {
    echo -e "$lock\n$suspend\n$logout\n$reboot\n$shutdown" | rofi -dmenu -dpi 1 \
        -p "$host" \
        -theme-str "textbox-uptime { str: \"$uptime\"; }" \
        -theme ${theme}
}

confirm_cmd() {
    echo -e "$yes\n$no" | rofi -theme-str 'window {location: center; anchor: center; fullscreen: false; width: 400px;}' \
        -theme-str 'mainbox {children: [ "message", "listview" ];}' \
        -theme-str 'listview {columns: 2; lines: 1;}' \
        -theme-str 'element-text {horizontal-align: 0.5;}' \
        -theme-str 'textbox {horizontal-align: 0.5;}' \
        -dmenu \
        -mesg 'Are you Sure?' \
        -theme ${theme} \
        -dpi 1
}

confirm() {
    [[ "$(confirm_cmd)" == "$yes" ]]
}

case "$(rofi_cmd)" in
    $shutdown) confirm && systemctl poweroff ;;
    $reboot) confirm && systemctl reboot ;;
    $lock) ~/.config/scripts/lock.sh ;;
    $suspend)
        confirm || exit 0
        playerctl pause 2>/dev/null
        pactl set-sink-mute @DEFAULT_SINK@ 1
        systemctl suspend
        ;;
    $logout) confirm && i3-msg exit ;;
esac
