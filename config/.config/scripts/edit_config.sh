#!/bin/sh

TERMINAL=${TERMINAL:-alacritty}
CONFIG_LIST="$HOME/.config/scripts/config.list"
DELIM="::"

options=$(awk -F "$DELIM" '{print $1}' "$CONFIG_LIST" | sort)
choice=$(echo -e "$options" | rofi -dmenu -i -p " " -dpi 1 -theme "$HOME/.config/rofi/edit_config.rasi")

if [[ -n "$choice" ]]; then
    file_to_edit=$(grep "^${choice}${DELIM}" "$CONFIG_LIST" | awk -F "$DELIM" '{print $2}')
    file_to_edit=$(echo "$file_to_edit" | sed "s|^~|$HOME|; s|\$HOME|$HOME|g")

    if [[ -n "$file_to_edit" ]]; then
        $TERMINAL -e vim "$file_to_edit"
        ~/.config/scripts/matugen-reload.sh
    else
        rofi -e "Error: Path not found for '$choice'."
    fi
fi
