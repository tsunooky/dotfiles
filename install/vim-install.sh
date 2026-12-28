#!/bin/bash
set -euo pipefail

PLUGINS=(
    tpope/vim-sensible
    vim-airline/vim-airline
    preservim/nerdtree
    scrooloose/syntastic
    maralla/completor.vim
    yggdroot/indentline
    matze/vim-move
    rhysd/vim-clang-format
    ludovicchabant/vim-gutentags
)
DIR="$HOME/.vim/pack/plugins/start"   # loaded by Vim itself, no plugin manager
export GIT_TERMINAL_PROMPT=0          # a removed repository must fail, not ask for a login

mkdir -p "$DIR"
pids=()
for repo in "${PLUGINS[@]}"; do
    [ -d "$DIR/${repo#*/}" ] && continue
    echo "Cloning $repo..."
    git clone -q --depth 1 "https://github.com/$repo" "$DIR/${repo#*/}" &
    pids+=($!)
done

failed=0
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
for doc in "$DIR"/*/doc; do vim -u NONE -es +"helptags $doc" +q || true; done
exit "$failed"
