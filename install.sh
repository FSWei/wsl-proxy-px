#!/bin/bash
# wsl-proxy-px installer
#
# Usage:
#   ./install.sh              # install with defaults
#   ./install.sh --uninstall  # remove everything
#
# What it does:
#   1. Creates ~/.local/share/px/ as the wrapper directory
#   2. Copies px-dispatch as the universal wrapper
#   3. Creates symlinks for each command in commands.conf
#   4. Adds wrapper dir to PATH (via .bashrc) — BEFORE /usr/bin
#
# After install, `git push` transparently uses proxy when Clash is on.
# No prefix needed. No config needed. No global proxy env vars.

set -euo pipefail

PX_HOME="${PX_HOME:-$HOME/.local/share/px}"
PX_BIN="$PX_HOME/bin"
PX_COMMANDS_FILE="${PX_COMMANDS_FILE:-$(dirname "$0")/commands.conf}"
PX_BASHRC_MARKER="# wsl-proxy-px: auto-proxy wrapper directory"

# Default commands to wrap
DEFAULT_COMMANDS="git curl wget pip pip3 npm npx node bun cargo rustup go docker"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# ---------------------------------------------------------------------------
# Uninstall
# ---------------------------------------------------------------------------
if [ "${1:-}" = "--uninstall" ]; then
    echo -e "${YELLOW}Uninstalling wsl-proxy-px...${NC}"
    rm -rf "$PX_BIN" 2>/dev/null || true
    # Remove PATH entry from .bashrc
    if [ -f "$HOME/.bashrc" ]; then
        sed -i "/$PX_BASHRC_MARKER/d" "$HOME/.bashrc"
        sed -i "\|$PX_BIN|d" "$HOME/.bashrc"
    fi
    echo -e "${GREEN}Uninstalled. Restart your shell for PATH changes to take effect.${NC}"
    exit 0
fi

# ---------------------------------------------------------------------------
# Install
# ---------------------------------------------------------------------------
echo -e "${GREEN}Installing wsl-proxy-px...${NC}"
echo "  Wrapper dir: $PX_BIN"

# Create directories
mkdir -p "$PX_BIN"

# Copy dispatcher
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
cp "$SCRIPT_DIR/bin/px-dispatch" "$PX_BIN/px-dispatch"
chmod +x "$PX_BIN/px-dispatch"

# Read command list
if [ -f "$PX_COMMANDS_FILE" ]; then
    COMMANDS=$(grep -v '^#' "$PX_COMMANDS_FILE" | grep -v '^$' | tr '\n' ' ')
else
    COMMANDS="$DEFAULT_COMMANDS"
fi

# Create symlinks
CREATED=0
SKIPPED=0
for cmd in $COMMANDS; do
    cmd=$(echo "$cmd" | tr -d '[:space:]')
    [ -z "$cmd" ] && continue
    
    TARGET="$PX_BIN/$cmd"
    if [ -e "$TARGET" ]; then
        echo -e "  ${YELLOW}skip${NC} $cmd (already exists)"
        SKIPPED=$((SKIPPED + 1))
        continue
    fi
    
    ln -s px-dispatch "$TARGET"
    echo -e "  ${GREEN}wrap${NC} $cmd"
    CREATED=$((CREATED + 1))
done

# Add to PATH in .bashrc (if not already there)
if [ -f "$HOME/.bashrc" ]; then
    if ! grep -q "$PX_BASHRC_MARKER" "$HOME/.bashrc"; then
        cat >> "$HOME/.bashrc" << EOF

$PX_BASHRC_MARKER
if [ -d "$PX_BIN" ]; then
    export PATH="$PX_BIN:\$PATH"
fi
EOF
        echo -e "  ${GREEN}added${NC} $PX_BIN to PATH in .bashrc"
    else
        echo -e "  ${YELLOW}skip${NC} PATH entry already in .bashrc"
    fi
fi

echo ""
echo -e "${GREEN}Done!${NC} Created $CREATED wrappers, skipped $SKIPPED."
echo ""
echo "Restart your shell or run: source ~/.bashrc"
echo ""
echo "Usage: just run commands normally:"
echo "  git push          # auto-proxied when Clash is on"
echo "  curl https://...  # auto-proxied when Clash is on"
echo "  pip install ...   # auto-proxied when Clash is on"
echo ""
echo "Configure: edit commands.conf to add/remove commands."
echo "Uninstall: ./install.sh --uninstall"
