#!/bin/bash
# Opens a terminal in the folder of the focused window, or in ~

ID=$(xprop -root _NET_ACTIVE_WINDOW | awk '{print $5}')
PID=$(xprop -id "$ID" _NET_WM_PID | awk '{print $3}')
CHILD_PID=$(pgrep -oP "$PID")
CWD=$(readlink -e "/proc/${CHILD_PID:-$PID}/cwd")

alacritty --working-directory "${CWD:-$HOME}"
