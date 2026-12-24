#!/bin/bash

playerctl --follow metadata --format '{{status}}|{{title}}' 2>/dev/null | while IFS='|' read -r STATUS TITLE; do
    case "$STATUS" in
        Playing) ICON="" ;;
        Paused) ICON="" ;;
        ""|Stopped) echo ""; continue ;;
        *) continue ;;
    esac

    [ ${#TITLE} -gt 30 ] && TITLE="${TITLE:0:27}..."
    TITLE=${TITLE//'%{'/'% {'} # no clickable Polybar tag from a title

    echo "$TITLE  %{A1:playerctl previous:}%{A} %{A1:playerctl play-pause:} $ICON %{A} %{A1:playerctl next:}%{A}"
done
