#!/bin/bash

clear
set -Eeuo pipefail

# ============================================================================
# CONFIGURATION
# ============================================================================

LOGFILE="/var/log/dotfiles-install.log"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMP_PKGS="/tmp/dotfiles-installed-pkgs.txt"
INSTALL_LAPTOP="no"   # set by configure_hardware
DETECTED_DPI="96"     # set by configure_hardware
FAILED_STEPS=()       # optional steps that failed, listed at the end
SEP_MAIN="════════════════════════════════════════════════════════════"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
YELLOW='\033[0;33m'
BOLD='\033[1m'
NC='\033[0m'

# ============================================================================
# LOGGING & ERROR HANDLING
# ============================================================================

log() {
    local msg="$1"
    # To stdout: clean for the user (keep colors)
    echo -e "$msg"
    # To logfile: add timestamp and strip colors for readability
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo -e "[$timestamp] $msg" | sed 's/\x1b\[[0-9;]*m//g' >> "${LOGFILE}" 2>/dev/null || true
}

log_main_title() {
    echo ""
    log "${BOLD}${BLUE}${SEP_MAIN}${NC}"
    log "${BOLD}${BLUE} $1${NC}"
    log "${BOLD}${BLUE}${SEP_MAIN}${NC}"
}

cleanup_on_error() {
    local exit_code=$?
    local line_number=$1
    local command=$2
    
    echo ""
    log "${RED}${SEP_MAIN}${NC}"
    log "${RED}✗ INSTALLATION FAILED${NC}"
    log "${RED}  Error in line ${line_number}: '${command}' (Exit code: ${exit_code})${NC}"
    log "${RED}  Full logs available at: ${LOGFILE}${NC}"
    log "${RED}${SEP_MAIN}${NC}"

    if [ -f "${TEMP_PKGS}" ]; then
        local pkgs
        pkgs=$(cat "${TEMP_PKGS}")
        if [ -n "$pkgs" ]; then
            log "${YELLOW}  Packages installed in this session: ${pkgs}${NC}"
        fi
    fi
    exit "${exit_code}"
}

trap 'cleanup_on_error $LINENO "$BASH_COMMAND"' ERR

# Ask for the password once, then refresh the sudo ticket in the background so
# it never expires during long steps (DKMS builds, AUR compilations...).
# Note: makepkg -s/-i deliberately runs "sudo -k" and always re-prompts, so no
# install script may use them (yay-install.sh installs with pacman -U instead).
SUDO_KEEPALIVE_PID=""
start_sudo_keepalive() {
    sudo -v
    ( while true; do sleep 60; sudo -n true || true; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &
    SUDO_KEEPALIVE_PID=$!
}
stop_sudo_keepalive() {
    [ -n "${SUDO_KEEPALIVE_PID}" ] && kill "${SUDO_KEEPALIVE_PID}" 2>/dev/null || true
}
trap stop_sudo_keepalive EXIT

# ============================================================================
# VISUALS
# ============================================================================

show_banner() {
    echo -e "${BOLD}${BLUE}╔══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BOLD}${BLUE}║${NC}  ${BOLD}${CYAN}      /\ ${NC}                                               ${BOLD}${BLUE}║${NC}"
    echo -e "${BOLD}${BLUE}║${NC}  ${BOLD}${CYAN}     /  \ ${NC}      ${BOLD}ARCH LINUX${NC}                              ${BOLD}${BLUE}║${NC}"
    echo -e "${BOLD}${BLUE}║${NC}  ${BOLD}${CYAN}    /    \ ${NC}     ${BOLD}DOTFILES INSTALLER${NC}                      ${BOLD}${BLUE}║${NC}"
    echo -e "${BOLD}${BLUE}║${NC}  ${BOLD}${CYAN}   /  /\  \ ${NC}    Setup & Configuration                   ${BOLD}${BLUE}║${NC}"
    echo -e "${BOLD}${BLUE}║${NC}  ${BOLD}${CYAN}  /  /  \  \ ${NC}                                           ${BOLD}${BLUE}║${NC}"
    echo -e "${BOLD}${BLUE}║${NC}  ${BOLD}${CYAN} /  /    \  \ ${NC}                                          ${BOLD}${BLUE}║${NC}"
    echo -e "${BOLD}${BLUE}╚══════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

# ============================================================================
# HARDWARE DETECTION
# ============================================================================

configure_hardware() {
    log_main_title "Hardware Detection"

    local install_laptop="no"
    if ls /sys/class/power_supply/BAT* 1> /dev/null 2>&1; then
        install_laptop="yes"
        log "${GREEN}✓ Laptop detected (Battery found)${NC}"
    else
        log "${CYAN}• Desktop detected (No battery)${NC}"
    fi

    INSTALL_LAPTOP="${install_laptop}"

    local detected_dpi="96"
    local current_res=""

    # Inside X (update run from i3): ask xrandr for the active mode
    if [ -n "${DISPLAY:-}" ] && command -v xrandr >/dev/null 2>&1; then
        current_res=$(xrandr 2>/dev/null | grep '\*' | awk '{print $1}' | head -n 1 || true)
    fi

    # Fresh install runs from a TTY with no X server: take the preferred mode
    # (first line of "modes") of the first connected output from the DRM sysfs.
    if [ -z "$current_res" ]; then
        local status
        for status in /sys/class/drm/card*-*/status; do
            [ -f "$status" ] && [ "$(cat "$status")" = "connected" ] || continue
            current_res=$(head -n 1 "$(dirname "$status")/modes" 2>/dev/null)
            [ -n "$current_res" ] && break
        done
    fi

    if [ -n "$current_res" ]; then
        local width=${current_res%%x*} height=${current_res#*x}
        height=${height%%[!0-9]*}
        # Ultrawide: same DPI as the 16:9 screen of the same height
        if [ $((height * 16 / 9)) -lt "$width" ]; then width=$((height * 16 / 9)); fi

        if [ "$width" -ge 3000 ]; then detected_dpi="192"; # 4K or high-res
        elif [ "$width" -ge 2500 ]; then detected_dpi="132"; # QHD
        elif [ "$width" -ge 2100 ]; then detected_dpi="120"; # 2K
        else detected_dpi="96"; fi # FHD (1920) or lower

        log "${GREEN}✓ Resolution: ${current_res} -> DPI set to ${detected_dpi}${NC}"
    else
        log "${YELLOW}⚠ No connected display found, defaulting to 96 DPI${NC}"
    fi

    DETECTED_DPI="${detected_dpi}"
}

# ============================================================================
# MAIN STEPS
# ============================================================================

initial_setup() {
    log_main_title "System Update & Essential Setup"
    log "${CYAN}• Configuring Pacman (Candy, Parallel Downloads & multilib)...${NC}"
    sudo sed -i '/ILoveCandy/d' /etc/pacman.conf
    sudo sed -i '/^\[options\]/a ILoveCandy' /etc/pacman.conf
    sudo sed -i 's/^#ParallelDownloads/ParallelDownloads/' /etc/pacman.conf
    sudo sed -i '/^#\[multilib\]/,/^#Include/ s/^#//' /etc/pacman.conf

    log "${CYAN}• Updating system...${NC}"
    if sudo pacman -Syu --noconfirm 2>&1 | tee -a "${LOGFILE}"; then
        log "${GREEN}✓ System updated successfully${NC}"
    else
        log "${RED}✗ Failed to update system. Check ${LOGFILE}${NC}"
        return 1
    fi

    log "${CYAN}• Enabling rfkill-unblock service...${NC}"
    if sudo systemctl enable rfkill-unblock@all 2>/dev/null; then
        log "${GREEN}✓ rfkill-unblock@all enabled${NC}"
    else
        log "${YELLOW}⚠ Failed to enable rfkill-unblock@all (service may not exist)${NC}"
    fi

    # makepkg defaults to a single job: AUR builds (i3lock-color...) use every core
    log "${CYAN}• Configuring makepkg (parallel builds, no debug packages)...${NC}"
    sudo mkdir -p /etc/makepkg.conf.d
    printf '%s\n' 'MAKEFLAGS="-j$(nproc)"' 'OPTIONS+=(!debug)' | sudo tee /etc/makepkg.conf.d/parallel.conf > /dev/null
}

# One transaction for everything: pacman runs its hooks only once
install_packages() {
    log_main_title "Installing Packages"
    local pkgs missing
    mapfile -t pkgs < <(grep -Ev '^(#|$)' "${SCRIPT_DIR}/install/pkgs.txt")
    [ "${INSTALL_LAPTOP}" = "yes" ] && pkgs+=(tlp tlp-rdw)
    pkgs+=($(bash "${SCRIPT_DIR}/install/gpu.sh" --list))

    # matugen moved from the AUR to the official repos: both packages conflict
    if pacman -Qq matugen-bin &>/dev/null; then
        sudo pacman -Rdd --noconfirm matugen-bin >> "${LOGFILE}" 2>&1
    fi

    mapfile -t missing < <(pacman -T "${pkgs[@]}" || true)
    if [ "${#missing[@]}" -eq 0 ]; then
        log "${CYAN}• ${#pkgs[@]} packages already installed${NC}"
        return 0
    fi
    log "${CYAN}• Installing ${#missing[@]} package(s): ${missing[*]}${NC}"
    sudo pacman -S --noconfirm --needed "${missing[@]}" 2>&1 | tee -a "${LOGFILE}"
    printf '%s\n' "${missing[@]}" >> "${TEMP_PKGS}"
    log "${GREEN}✓ Packages installed${NC}"
}

# run_install_script <script> <label> [long]
# Runs install/<script> with its output in the log file. "long" adds a hint so
# a multi-minute step (DKMS build, AUR compilation) does not look frozen.
run_install_script() {
    local script="$1" label="$2" long="${3:-}"
    if [ ! -f "${SCRIPT_DIR}/install/${script}" ]; then
        log "${YELLOW}⚠ install/${script} not found, skipping ${label}${NC}"
        return 0
    fi
    if [ -n "$long" ]; then
        log "${CYAN}• ${label}... (can take several minutes: tail -f ${LOGFILE})${NC}"
    else
        log "${CYAN}• ${label}...${NC}"
    fi
    bash "${SCRIPT_DIR}/install/${script}" >> "${LOGFILE}" 2>&1 || { log "${RED}✗ ${label} failed${NC}"; return 1; }
    log "${GREEN}✓ ${label} done${NC}"
}

# Optional step: a failure is listed at the end instead of stopping the installation
try_install_script() {
    run_install_script "$@" || FAILED_STEPS+=("$2")
}

run_scripts() {
    log_main_title "Additional Components"

    if command -v yay &>/dev/null; then
        log "${CYAN}• yay already installed, skipping.${NC}"
    else
        try_install_script "yay-install.sh" "Installing yay (AUR helper)"
    fi

    try_install_script "i3lock-color-install.sh" "Checking/Installing i3lock-color" long
    try_install_script "ly.sh" "Configuring ly"
    try_install_script "wifi.sh" "Configuring Wi-Fi (iwd)"
    try_install_script "firefox.sh" "Configuring firefox"
    try_install_script "zsh-install.sh" "Configuring zsh"
    try_install_script "wallpapers.sh" "Downloading wallpapers"

    if [[ "${INSTALL_LAPTOP}" == "yes" ]]; then
        try_install_script "laptop.sh" "Applying laptop optimizations (TLP, touchpad)"
    fi
}

# After the configuration files: a failure here must not leave them uninstalled
run_boot_scripts() {
    log_main_title "Bootloader & Graphics"
    try_install_script "grub.sh" "Configuring grub"
    try_install_script "gpu.sh" "Configuring GPU drivers" long
}

# Copies config/ to ~, except the files edited since the last installation: they
# are kept, or shown with a question when the new version changes them too.
install_configs() {
    local ref="$HOME/.local/state/dotfiles/config" f base answer   # last installed version
    local new="$ref.new" tmp="$ref.tmp"
    rm -rf "$new" "$tmp"
    mkdir -p "$new"
    cp -a "${SCRIPT_DIR}/config/." "$new"
    sed -i "s/{{DPI}}/${DETECTED_DPI}/g" "$new/.config/polybar/config.ini"
    echo "Xft.dpi: ${DETECTED_DPI}
Xft.autohint: 0
Xft.lcdfilter: lcddefault
Xft.hintstyle: hintfull
Xft.hinting: 1
Xft.antialias: 1
Xft.rgba: rgb" > "$new/.Xresources"
    cp -a "$new" "$tmp"

    # Our own first-run line is not a user edit (finalize adds it back if needed)
    sed -i '/exec.*autostart_once\.sh/d' ~/.config/i3/config 2>/dev/null || true

    if [ ! -d "$ref" ]; then
        rm -rf ~/.config/nvim
        cp -a "$tmp/." ~/
        mv "$new" "$ref"
        rm -rf "$tmp"
        return 0
    fi

    while IFS= read -r -d '' -u 3 f; do
        if [ ! -f ~/"$f" ] || cmp -s ~/"$f" "$new/$f"; then continue; fi
        if cmp -s ~/"$f" "$ref/$f"; then
            # Not edited: updated below, or removed if Neovim no longer uses it
            if [[ "$f" == .config/nvim/* && ! -e "$new/$f" ]]; then rm -f ~/"$f"; fi
            continue
        fi
        [ -e "$new/$f" ] || continue
        if ! cmp -s "$ref/$f" "$new/$f"; then
            log "${YELLOW}⚠ ~/${f}: changed by you and by the update. Your changes:${NC}"
            base="$ref/$f"
            [ -e "$base" ] || base="$new/$f"
            diff -u --color=auto "$base" ~/"$f" || true
            read -rp "Keep your version? [Y/n] " answer || answer=""
            [[ "$answer" =~ ^[nN] ]] && continue
        fi
        log "${CYAN}• Kept your version of ~/${f}${NC}"
        rm -f "$tmp/$f"
    done 3< <(find "$ref" "$new" -type f -printf '%P\0' | sort -zu)

    cp -a "$tmp/." ~/
    mv --exchange -T "$new" "$ref"   # atomic: an interruption never loses the reference
    rm -rf "$new" "$tmp"
}

finalize() {
    log_main_title "Finalizing Setup"

    local is_update=false
    if [ -f "$HOME/.curbg" ]; then
        is_update=true
    fi

    log "${CYAN}• Copying configuration files...${NC}"
    install_configs
    log "${GREEN}✓ Configuration files copied${NC}"

    # dunstrc, flameshot.ini, lock.sh and every colors.* file are generated by
    # matugen from ~/.config/matugen/templates: render them now from the current
    # wallpaper so template changes apply immediately. On a fresh install this
    # is done by autostart_once.sh at the first i3 start.
    if [ -f "$HOME/.curbg" ] && command -v matugen >/dev/null 2>&1; then
        log "${CYAN}• Rendering matugen templates from the current wallpaper...${NC}"
        if ~/.config/scripts/matugen-reload.sh >> "${LOGFILE}" 2>&1; then
            log "${GREEN}✓ Templates rendered${NC}"
        else
            log "${YELLOW}⚠ matugen failed, run 'bg <image>' after reboot (see ${LOGFILE})${NC}"
            FAILED_STEPS+=("Rendering matugen templates")
        fi
    fi

    # Only Downloads: no xdg-user-dirs, which would also create Music, Documents...
    mkdir -p ~/Downloads

    log "${CYAN}• Enabling system services...${NC}"
    sudo systemctl enable NetworkManager 2>/dev/null || true
    sudo systemctl enable --now bluetooth.service 2>/dev/null || true
    # Already enabled by the package presets on Arch; harmless, kept for other setups
    systemctl --user enable pipewire-pulse wireplumber 2>/dev/null || true
    # Weekly pacman cache cleanup, keeping one version of each package
    sudo mkdir -p /etc/systemd/system/paccache.service.d \
        && printf '[Service]\nExecStart=\nExecStart=/usr/bin/paccache -rk1\n' | sudo tee /etc/systemd/system/paccache.service.d/keep.conf > /dev/null \
        && sudo systemctl enable --now paccache.timer 2>/dev/null || FAILED_STEPS+=("Pacman cache cleanup")
    log "${GREEN}✓ Services enabled (Network, Bluetooth, Audio)${NC}"

    if [ "$is_update" = "false" ]; then
        log "${CYAN}• Creating first-run wallpaper setup...${NC}"
        cat > ~/.config/i3/autostart_once.sh << 'EOF'
#!/bin/bash
[ -f ~/.wallpapers/default.jpg ] && ~/.config/scripts/change_wallpaper.sh ~/.wallpapers/default.jpg
sed -i '/exec.*autostart_once\.sh/d' ~/.config/i3/config
rm -f ~/.config/i3/autostart_once.sh
i3-msg restart
pywalfox update
EOF
        chmod +x ~/.config/i3/autostart_once.sh
        grep -q 'autostart_once\.sh' ~/.config/i3/config \
            || echo "exec_always --no-startup-id ~/.config/i3/autostart_once.sh" >> ~/.config/i3/config
        log "${GREEN}✓ First-run setup configured${NC}"
    else
        log "${CYAN}• Update detected, skipping first-run wallpaper setup.${NC}"
    fi

    # Needs ~/.vimrc, so it must run after the configuration files are copied
    try_install_script "vim-install.sh" "Installing Vim plugins"
}

# ============================================================================
# MAIN
# ============================================================================

main() {
    if [ "$EUID" -eq 0 ]; then
        echo -e "${RED}Error: Do not run this script as root. Use a regular user with sudo privileges.${NC}"
        exit 1
    fi

    show_banner

    start_sudo_keepalive
    # Owned by the user so that log() and the sub-scripts can append to it directly
    sudo touch "${LOGFILE}" && sudo chown "$(id -un)" "${LOGFILE}" && sudo chmod 644 "${LOGFILE}"
    > "${TEMP_PKGS}"

    initial_setup
    configure_hardware
    install_packages
    run_scripts
    finalize
    run_boot_scripts

    rm -f "${TEMP_PKGS}"

    echo ""
    log "${GREEN}${SEP_MAIN}${NC}"
    if [ "${#FAILED_STEPS[@]}" -eq 0 ]; then
        log "${GREEN}✓ INSTALLATION COMPLETED SUCCESSFULLY${NC}"
    else
        log "${YELLOW}⚠ INSTALLATION COMPLETED, but these steps failed (run it again to retry):${NC}"
        for step in "${FAILED_STEPS[@]}"; do log "${YELLOW}  ✗ ${step}${NC}"; done
    fi
    log "${GREEN}  Please reboot your system.${NC}"
    log "${GREEN}  Full logs available at: ${LOGFILE}${NC}"
    log "${GREEN}${SEP_MAIN}${NC}"
    echo ""
}

main
