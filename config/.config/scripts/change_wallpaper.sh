#!/bin/sh

if [ -z "$1" ]; then
  echo "Usage: bg <path_to_wallpaper>"
  exit 1
fi
if [ ! -f "$1" ]; then
  echo "Error: File not found: $1."
  exit 1
fi

i3 workspace 42 > /dev/null
sleep 0.1
realpath -s "$1" > ~/.curbg
~/.config/scripts/matugen-reload.sh "$1" &
feh --bg-fill "$1"
wait
sleep 0.5
i3 workspace back_and_forth > /dev/null
