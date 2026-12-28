#!/bin/bash
# Opens the notebook, or focuses it when it is already open

exec 9> "${XDG_RUNTIME_DIR:-/tmp}/note.lock"
if ! flock -n 9; then
    i3-msg '[title="notebook"] focus'
    exit 0
fi
echo -ne "\033]0;notebook\007"
vim ~/.note.txt +startinsert 9>&-
