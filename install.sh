#!/bin/bash

# Remote Installation Script - Clones repo and runs setup
# Compatible with: curl -sSL <raw-github-url> | bash

set -euo pipefail

REPO_URL="https://github.com/tsunooky/dotfiles.git"
INSTALL_DIR=$(mktemp -d -t dotfiles-install.XXXXXX)
trap 'rm -rf "$INSTALL_DIR"' EXIT

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;36m'
NC='\033[0m'

echo ""
echo -e "${BLUE}Cloning dotfiles repository...${NC}"

if ! command -v git &>/dev/null; then
    echo -e "${BLUE}Git not found. Installing git...${NC}"
    sudo pacman -Syu --noconfirm --needed git
fi

if git clone --depth 1 "${REPO_URL}" "${INSTALL_DIR}"; then
    echo -e "${GREEN}✓ Repository cloned${NC}"
else
    echo -e "${RED}✗ Failed to clone repository${NC}"
    exit 1
fi

cd "${INSTALL_DIR}"

# Run main installation. stdin is the curl pipe when run as "curl ... | sh":
# hand the real terminal to setup.sh so prompts (sudo...) work.
echo ""
STDIN=/dev/stdin
( : < /dev/tty ) 2>/dev/null && STDIN=/dev/tty
bash ./setup.sh < "${STDIN}"
