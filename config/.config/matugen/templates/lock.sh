#!/bin/bash

pgrep -x i3lock > /dev/null && exit

blank="00000000"
circle_bg={{colors.on_primary.default.hex}}
circle={{colors.primary.default.hex}}
error={{colors.error.default.hex}}

# Shows an empty workspace on every screen
shown=$(i3-msg -t get_workspaces | sed 's/{"id"/\n&/g' \
    | sed -nE 's/.*"name":"([^"]+)","visible":true,"focused":(true|false).*"output":"([^"]+)".*/\2 \3 \1/p' | sort)
n=42
while read -r _ output _; do
    i3-msg "focus output $output; workspace number $((n++))"
done <<< "$shown"

paused=$(dunstctl is-paused)
dunstctl set-paused true

# An open menu would prevent i3lock from starting
killall -q rofi
i3lock -n -c $blank \
    --inside-color=$blank \
    --insidever-color=$blank \
    --insidewrong-color=$blank \
    --ring-color=$circle_bg \
    --ringver-color=$circle \
    --ringwrong-color=$error \
    --keyhl-color=$circle \
    --bshl-color=$error \
    --line-color=$blank \
    --verif-color=$circle \
    --wrong-color=$error \
    --modif-color=$circle_bg &

# i3lock keeps its own copy until the screen is locked, then the PC can sleep
[ -n "$XSS_SLEEP_LOCK_FD" ] && exec {XSS_SLEEP_LOCK_FD}<&-
trap 'kill $!' TERM
wait

dunstctl set-paused "${paused:-false}"
while read -r _ output name; do
    i3-msg "focus output $output; workspace \"$name\"; move workspace to output $output"
done <<< "$shown"
