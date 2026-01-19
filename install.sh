#!/bin/bash
# =============================================================================
# Ralph Runner - Installation Script
# =============================================================================
# One-line installation:
#   curl -fsSL https://raw.githubusercontent.com/ridwanspace/ralph-runnner/main/install.sh | bash
# =============================================================================

set -euo pipefail

# Configuration
REPO_URL="${RALPH_REPO_URL:-https://github.com/ridwanspace/ralph-runnner.git}"
INSTALL_DIR="${RALPH_INSTALL_DIR:-$HOME/.ralph-runner}"
BIN_DIR="${RALPH_BIN_DIR:-$HOME/.local/bin}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}"
echo "╔═══════════════════════════════════════════════════════════╗"
echo "║           Ralph Runner - Installation                     ║"
echo "║     Autonomous Task Execution for Claude Code             ║"
echo "╚═══════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Check dependencies
echo -e "${BLUE}Checking dependencies...${NC}"

check_dep() {
    if ! command -v "$1" &> /dev/null; then
        echo -e "${RED}✗ $1 not found${NC}"
        return 1
    else
        echo -e "${GREEN}✓ $1${NC}"
        return 0
    fi
}

deps_ok=true
check_dep "bash" || deps_ok=false
check_dep "jq" || { echo -e "${YELLOW}  Install: sudo apt install jq (or brew install jq)${NC}"; deps_ok=false; }
check_dep "git" || deps_ok=false

# Claude is optional at install time
if command -v claude &> /dev/null; then
    echo -e "${GREEN}✓ claude${NC}"
else
    echo -e "${YELLOW}! claude not found (needed for running tasks)${NC}"
    echo -e "${YELLOW}  Install: npm install -g @anthropic-ai/claude-code${NC}"
fi

if ! $deps_ok; then
    echo -e "${RED}Please install missing dependencies and try again.${NC}"
    exit 1
fi

echo ""

# Remove old installation if exists
if [[ -d "$INSTALL_DIR" ]]; then
    echo -e "${YELLOW}Existing installation found at $INSTALL_DIR${NC}"
    echo -n "Remove and reinstall? (y/N) "
    read -r response
    if [[ "$response" == "y" || "$response" == "Y" ]]; then
        rm -rf "$INSTALL_DIR"
    else
        echo "Aborting."
        exit 0
    fi
fi

# Clone or download
echo -e "${BLUE}Installing to $INSTALL_DIR...${NC}"

if [[ "$REPO_URL" == "LOCAL" ]]; then
    # Local installation (for development)
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    cp -r "$SCRIPT_DIR" "$INSTALL_DIR"
elif command -v git &> /dev/null; then
    git clone --depth 1 "$REPO_URL" "$INSTALL_DIR"
else
    # Fallback to tarball
    TARBALL_URL="${REPO_URL%.git}/archive/main.tar.gz"
    curl -fsSL "$TARBALL_URL" | tar xz
    mv ralph-runner-main "$INSTALL_DIR"
fi

# Make scripts executable
chmod +x "$INSTALL_DIR/ralph.sh"
chmod +x "$INSTALL_DIR/lib/"*.sh
chmod +x "$INSTALL_DIR/presets/"*.sh

# Create bin directory and symlink
echo -e "${BLUE}Creating symlink...${NC}"
mkdir -p "$BIN_DIR"
ln -sf "$INSTALL_DIR/ralph.sh" "$BIN_DIR/ralph"

echo ""
echo -e "${GREEN}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║           Installation Complete! 🎉                        ║${NC}"
echo -e "${GREEN}╚═══════════════════════════════════════════════════════════╝${NC}"
echo ""
echo "Ralph Runner installed to: $INSTALL_DIR"
echo "Symlink created at: $BIN_DIR/ralph"
echo ""

# Check if BIN_DIR is in PATH
if [[ ":$PATH:" != *":$BIN_DIR:"* ]]; then
    echo -e "${YELLOW}Add to your shell profile (~/.bashrc, ~/.zshrc, etc.):${NC}"
    echo ""
    echo "  export PATH=\"$BIN_DIR:\$PATH\""
    echo ""
fi

echo "Quick Start:"
echo "  1. cd your-project"
echo "  2. ralph init"
echo "  3. ralph run phase1"
echo ""
echo "Documentation: https://github.com/ridwanspace/ralph-runnner"
echo ""
