#!/usr/bin/env bash
set -euo pipefail

# =============================================================================
# deepseekclaude — Run Claude Code backed by DeepSeek's API
# =============================================================================
#
# This script installs and configures Claude Code (Anthropic's official CLI)
# to use DeepSeek as the model backend via DeepSeek's Anthropic-compatible
# API endpoint.
#
# Quick one-liner:
#   export DEEPSEEK_API_KEY="sk-..."
#   curl -fsSL https://raw.githubusercontent.com/YOUR_USER/deepseekclaude/master/install.sh | bash
#
# Or clone and run:
#   git clone https://github.com/YOUR_USER/deepseekclaude.git
#   cd deepseekclaude && ./install.sh
# =============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log()  { echo -e "${GREEN}[+]${NC} $*"; }
warn() { echo -e "${YELLOW}[!]${NC} $*"; }
err()  { echo -e "${RED}[x]${NC} $*"; }
info() { echo -e "${CYAN}[*]${NC} $*"; }

# ---------------------------------------------------------------------------
# Config
# ---------------------------------------------------------------------------
DEEPSEEK_API_KEY="${DEEPSEEK_API_KEY:-}"
CLAUDE_DATA_DIR="${HOME}/.claude-deepseek"
MODEL_PRIMARY="${DEEPSEEK_MODEL:-deepseek-chat}"
MODEL_FAST="${DEEPSEEK_MODEL_FAST:-deepseek-chat}"

# ---------------------------------------------------------------------------
# 1. Check prerequisites
# ---------------------------------------------------------------------------
check_prereqs() {
    log "Checking prerequisites..."

    if ! command -v node &>/dev/null; then
        err "Node.js is required but not found."
        err "Install it: https://nodejs.org  or via your package manager."
        exit 1
    fi
    info "Node.js $(node --version) — OK"

    if ! command -v npm &>/dev/null; then
        err "npm is required but not found."
        exit 1
    fi
    info "npm $(npm --version) — OK"
}

# ---------------------------------------------------------------------------
# 2. Install Claude Code (official Anthropic CLI)
# ---------------------------------------------------------------------------
install_claude() {
    if command -v claude &>/dev/null; then
        local ver
        ver=$(claude --version 2>&1 || echo "unknown")
        info "Claude Code already installed: ${ver}"
        read -rp "    Reinstall/upgrade? [y/N] " yn
        case "$yn" in
            [Yy]* ) ;;
            * ) return 0 ;;
        esac
    fi

    log "Installing Claude Code via npm..."
    npm install -g @anthropic-ai/claude-code
    info "Claude Code installed."
}

# ---------------------------------------------------------------------------
# 3. Configure DeepSeek as model backend
# ---------------------------------------------------------------------------
configure_deepseek() {
    log "Configuring DeepSeek backend..."

    # Prompt for API key if not already in the environment
    if [[ -z "$DEEPSEEK_API_KEY" ]]; then
        read -rsp "Enter your DeepSeek API key (https://platform.deepseek.com): " DEEPSEEK_API_KEY
        echo
        if [[ -z "$DEEPSEEK_API_KEY" ]]; then
            err "No API key provided. Aborting."
            exit 1
        fi
    fi

    # Create dedicated Claude data directory for the DeepSeek profile
    mkdir -p "${CLAUDE_DATA_DIR}/projects"

    # Write credentials
    cat > "${CLAUDE_DATA_DIR}/.credentials.json" <<CRED
{
  "deepseekApi": {
    "apiKey": "${DEEPSEEK_API_KEY}"
  }
}
CRED

    # Write settings with environment overrides
    cat > "${CLAUDE_DATA_DIR}/settings.json" <<SETTINGS
{
  "theme": "dark",
  "env": {
    "ANTHROPIC_BASE_URL": "https://api.deepseek.com/anthropic",
    "ANTHROPIC_MODEL": "${MODEL_PRIMARY}",
    "ANTHROPIC_DEFAULT_OPUS_MODEL": "${MODEL_PRIMARY}",
    "ANTHROPIC_DEFAULT_SONNET_MODEL": "${MODEL_PRIMARY}",
    "ANTHROPIC_DEFAULT_HAIKU_MODEL": "${MODEL_FAST}",
    "CLAUDE_CODE_SUBAGENT_MODEL": "${MODEL_FAST}",
    "CLAUDE_CODE_EFFORT_LEVEL": "max",
    "CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS": "1",
    "ANTHROPIC_AUTH_TOKEN": "${DEEPSEEK_API_KEY}",
    "ANTHROPIC_API_KEY": "${DEEPSEEK_API_KEY}"
  }
}
SETTINGS

    log "Configuration written to ${CLAUDE_DATA_DIR}/"
}

# ---------------------------------------------------------------------------
# 4. Create wrapper script
# ---------------------------------------------------------------------------
create_wrapper() {
    local wrapper="${HOME}/.local/bin/deepseekclaude"
    mkdir -p "$(dirname "$wrapper")"

    cat > "$wrapper" <<'WRAPPER'
#!/usr/bin/env bash
# deepseekclaude — Claude Code with DeepSeek backend

# Allow env overrides, fall back to values set at install time
export ANTHROPIC_BASE_URL="https://api.deepseek.com/anthropic"
export ANTHROPIC_MODEL="${DEEPSEEK_MODEL:-deepseek-chat}"
export ANTHROPIC_DEFAULT_OPUS_MODEL="${DEEPSEEK_MODEL:-deepseek-chat}"
export ANTHROPIC_DEFAULT_SONNET_MODEL="${DEEPSEEK_MODEL:-deepseek-chat}"
export ANTHROPIC_DEFAULT_HAIKU_MODEL="${DEEPSEEK_MODEL_FAST:-deepseek-chat}"
export CLAUDE_CODE_SUBAGENT_MODEL="${DEEPSEEK_MODEL_FAST:-deepseek-chat}"
export CLAUDE_CODE_EFFORT_LEVEL="${CLAUDE_CODE_EFFORT_LEVEL:-max}"
export CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS="1"
export ANTHROPIC_AUTH_TOKEN="${ANTHROPIC_AUTH_TOKEN:-${DEEPSEEK_API_KEY}}"
export ANTHROPIC_API_KEY="${ANTHROPIC_API_KEY:-${DEEPSEEK_API_KEY}}"

exec claude "$@"
WRAPPER
    chmod +x "$wrapper"

    # Ensure ~/.local/bin is on PATH
    if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
        warn "~/.local/bin is not on your PATH."
        echo
        echo "  Add it with:  export PATH=\"\$HOME/.local/bin:\$PATH\""
        echo

        local profile
        case "${SHELL##*/}" in
            zsh)  profile="$HOME/.zshrc" ;;
            bash) profile="$HOME/.bashrc" ;;
            fish) profile="$HOME/.config/fish/config.fish" ;;
            *)    profile="" ;;
        esac

        if [[ -n "$profile" ]]; then
            read -rp "    Add to ${profile}? [Y/n] " yn
            case "$yn" in
                [Nn]* ) ;;
                * )
                    echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$profile"
                    log "PATH added to ${profile}"
                    ;;
            esac
        fi
    fi

    log "Wrapper installed: ${wrapper}"
}

# ---------------------------------------------------------------------------
# 5. Shell aliases (optional)
# ---------------------------------------------------------------------------
setup_aliases() {
    log "Setting up shell aliases..."

    local profile
    case "${SHELL##*/}" in
        zsh)  profile="$HOME/.zshrc" ;;
        bash) profile="$HOME/.bashrc" ;;
        fish) profile="$HOME/.config/fish/config.fish" ;;
        *)    profile="" ;;
    esac

    if [[ -z "$profile" ]]; then
        warn "Unknown shell. Skipping aliases."
        return
    fi

    local marker="# deepseekclaude aliases"
    if grep -qF "$marker" "$profile" 2>/dev/null; then
        info "Aliases already present in ${profile}"
        return
    fi

    cat >> "$profile" <<ALIASES

${marker}
alias dsclaude='deepseekclaude'
alias dsc='deepseekclaude'
ALIASES

    log "Aliases added to ${profile} (dsclaude, dsc)"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
main() {
    echo
    echo -e "${CYAN}=====================================${NC}"
    echo -e "${CYAN}   deepseekclaude installer${NC}"
    echo -e "${CYAN}   Claude Code + DeepSeek backend${NC}"
    echo -e "${CYAN}=====================================${NC}"
    echo

    check_prereqs
    install_claude
    configure_deepseek
    create_wrapper
    setup_aliases

    echo
    log "All done!"
    echo
    echo -e "  Launch:    ${GREEN}deepseekclaude${NC}"
    echo -e "  (or:       ${GREEN}dsclaude${NC} / ${GREEN}dsc${NC} after restarting your shell)"
    echo
    echo -e "  Model:     ${CYAN}${MODEL_PRIMARY}${NC} (primary)"
    echo -e "  Model:     ${CYAN}${MODEL_FAST}${NC} (fast / sub-agent)"
    echo
    echo -e "  Set custom models:"
    echo -e "    export DEEPSEEK_MODEL=deepseek-reasoner"
    echo
    echo -e "  Get an API key: ${CYAN}https://platform.deepseek.com${NC}"
    echo
}

main "$@"
