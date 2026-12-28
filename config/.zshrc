# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# ----------------------
# ZSH CORE CONFIGURATION
# ----------------------

# Enable advanced completion system
autoload -Uz compinit && compinit

# Enable colors
autoload -U colors && colors

# Completion menu style
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# ----------------------------
# ENVIRONMENT VARIABLES & PATH
# ----------------------------

export EDITOR=vim

export PATH=$PATH:~/.local/bin/
export PATH=$PATH:~/.cargo/bin/

# Ensure unique paths (Zsh specific)
typeset -U path
export PATH

# TAB colors
if [ -x /usr/bin/dircolors ]; then
    eval "$(dircolors -b)"
fi

# Use bat for colored man pages
export MANPAGER="sh -c 'awk '\''{ gsub(/\x1B\[[0-9;]*m/, \"\", \$0); gsub(/.\x08/, \"\", \$0); print }'\'' | bat -p -lman'"

# -----------------------
# HISTORY & SHELL OPTIONS
# -----------------------

HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=20000

# Share history and ignore duplicates
setopt APPEND_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS
HISTORY_IGNORE="(lsd|sl|ls|l|ll|la|cd|exit|clear|history|bg|fg)"

# Navigation options
setopt AUTO_CD

# Fix weird keys mapping
bindkey -e
bindkey "^[[H"  beginning-of-line      # Home
bindkey "^[[F"  end-of-line            # End
bindkey "^[[3~" delete-char            # Delete
bindkey "^?"    backward-delete-char   # Backspace
# Fix Ctrl + Arrows
bindkey '^[[1;5C' forward-word         # Ctrl + Right
bindkey '^[[1;5D' backward-word        # Ctrl + Left
# Fix Home/End variants
bindkey '^[[1~' beginning-of-line
bindkey '^[[4~' end-of-line
# Other fixes
autoload -U select-word-style
select-word-style bash
bindkey \^U backward-kill-line

# ------------------------------
# GENERAL ALIASES & REPLACEMENTS
# ------------------------------

# Colorize standard commands
alias diff='diff --color=auto'
alias grep='grep --color=auto'
alias ip='ip -color=auto'
alias cat='bat -pp'
alias cqt='bat -pp'
alias l='lsd'
alias ls='lsd'
alias sl='lsd'
alias la='lsd -A'
alias ll='lsd -l'
alias tree='lsd --tree'

# -----------
# GIT ALIASES
# -----------

alias gs='git status'
alias ga='git add'
alias gc='git commit -m'
alias gp='git push'
alias gpu='git pull'
alias gl="git log --graph --abbrev-commit --decorate --format=format:'%C(bold green)%h%C(reset) - %C(bold cyan)%aD%C(reset) %C(bold yellow)(%ar)%C(reset)%C(auto)%d%C(reset)%n''          %C(white)%s%C(reset) %C(dim white)- %an%C(reset)' --all"
alias gpt='git push --follow-tags'
alias gd='git diff | bat -pp'

# Create an annotated tag
gt() {
    git tag -a "$1" -m "$1"
}

# Go to the root of current git repository
cdg() {
    local root_dir
    root_dir=$(git rev-parse --show-toplevel 2>/dev/null)
    if [[ -n "$root_dir" ]]; then
        cd "$root_dir"
    else
        echo "Error : You are not in a Git repository." >&2
        return 1
    fi
}

# All in one git command
gg() {
    (
        cdg && git add . || return 1
        if ! git diff --cached --quiet || git rev-parse -q --verify MERGE_HEAD > /dev/null; then
            git commit -m "added features" || return 1
        fi
        if [ $# -eq 1 ]; then
            gt "$1" && git push --follow-tags
        else
            git push
        fi
    )
}

# ---------------------
# EPITA & C PROGRAMMING
# ---------------------

# Spawns a new terminal in the current directory
alias double='alacritty --working-directory "$PWD" > /dev/null 2>&1 & disown'

# School shortcuts
alias intra="firefox https://intra.forge.epita.fr/"
alias moodle="firefox https://moodle.epita.fr/my/"
alias forge="firefox https://cri.epita.fr/"

# C Dev shortcuts
alias makec="make && make check && make clean"
alias gcw="gcc -std=c99 -pedantic -Werror -Wall -Wextra -Wvla"
alias cf="clang-format -i"

# -----------------
# UTILITY FUNCTIONS
# -----------------

# Create a directory and enter it
mkcd() {
    mkdir -p "$1" && cd "$1"
}

# Smart archive extractor
extract() {
    local f rc=0
    for f in "$@"; do
        [[ $f == /* ]] || f=./$f
        if [ -f "$f" ]; then
            case $f in
                *.tar.bz2|*.tbz2)  tar xjf "$f"        ;;
                *.tar.gz|*.tgz)    tar xzf "$f"        ;;
                *.tar.xz|*.txz)    tar xJf "$f"        ;;
                *.tar.zst)         tar --zstd -xf "$f" ;;
                *.tar)             tar xf "$f"         ;;
                *.bz2)             bunzip2 -k "$f"     ;;
                *.gz|*.Z)          gunzip -k "$f"      ;;
                *.xz)              unxz -k "$f"        ;;
                *.zst)             unzstd -k "$f"      ;;
                *.zip)             unzip "$f"          ;;
                *.7z)              7z x "$f"           ;;
                *.rar)             unrar x "$f"        ;;
                *)                 echo "Don't know how to extract '$f'..."; false ;;
            esac || rc=1
        else
            echo "'$f' is not a valid file!"
            rc=1
        fi
    done
    return $rc
}

# Extract every archive from Downloads here
extpls() {
    setopt local_options null_glob
    local f base

    for f in ~/Downloads/*.(tar|bz2|gz|tbz2|tgz|zip|Z|rar|7z|xz|txz|zst)(.); do
        base=./${f:t}
        if [[ ! $f -ef $base ]]; then
            if [ -e "$base" ]; then
                echo "'$base' already exists, skipped"
                continue
            fi
            mv "$f" "$base"
        fi
        # No stdin: declining an overwrite would count as a success
        extract "$base" < /dev/null && rm "$base"
    done
}

# Clipboard utilities
copy() {
    cat "$@" | xsel -b
}

copyname() {
    (
        for file in "$@"; do
            if [ -f "$file" ]; then
                echo "$file"
                cat "$file"
                echo
            fi
        done
    ) | xsel -b
}

clipall() {
    find . -type d -name '.git' -prune -o -type f -print0 | while IFS= read -r -d '' file; do
        if file "$file" | grep -q "text"; then
            echo "[$file] :"
            cat "$file"
            echo ""
        fi
    done | xsel -b
    
    echo "Clipped everything recursively from ./* (excluding .git and binaries) !"
}

# ------
# CONFIG
# ------

# Wallpaper & Matugen scripts
alias bg='~/.config/scripts/change_wallpaper.sh'
alias rbg='(~/.config/scripts/random_wallpaper.sh &)'
alias bgdir='cd ~/.wallpapers'
bgadd() {
    cp "$1" ~/.wallpapers
}

# Custom aliases
alias err='echo $?'
alias tarpls='extpls'
alias clip='copy'
alias clipfiles='copyname'
alias repo='cdg'
alias ff='fastfetch'
alias clsw="rm -r ~/.cache/vim/swap"
alias todo="~/.config/scripts/todo"

# Updates pacman, AUR and flatpak packages, then cleans the package caches
function update {
    if (( $+commands[yay] )); then
        yay -Syu && yay -Sc --aur --noconfirm
    else
        sudo pacman -Syu
    fi && sudo paccache -rk1 && sudo paccache -ruk0
    if (( $+commands[flatpak] )); then flatpak update; fi
}

# Config alias
alias conf="~/.config/scripts/edit_config.sh"
alias update-conf="curl -fsSL https://raw.githubusercontent.com/tsunooky/dotfiles/main/install.sh | sh"

# ----- Prompt init with starship -----
eval "$(starship init zsh)"

# -----------------------------
# ZSH PLUGINS (Arch Linux path)
# -----------------------------

# autosuggestions
if [ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ]; then
    source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh
    ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=60' # Make suggestion darker grey
fi

# Syntax highlighting
if [ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]; then
    source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
    ZSH_HIGHLIGHT_STYLES+=(arg0 fg=blue precommand fg=blue,underline) # Wallpaper color
fi
