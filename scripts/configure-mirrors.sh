#!/usr/bin/env bash
# configure-mirrors.sh — Auto-configure fastest mirrors for Hermes ecosystem.
# Usage:
#   bash scripts/configure-mirrors.sh --apply    # apply best mirrors
#   bash scripts/configure-mirrors.sh --restore # rollback to .bak files
#   bash scripts/configure-mirrors.sh --status   # show current config

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE="${1:---status}"

# ---------------------------------------------------------------------------
# Colors
# ---------------------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

info() { echo -e "${BLUE}[INFO]${NC} $*"; }
ok()   { echo -e "${GREEN}[OK]${NC}   $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
err()  { echo -e "${RED}[ERR]${NC}  $*"; }

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
backup_file() {
    local f="$1"
    if [ -f "$f" ] && [ ! -f "$f.bak" ]; then
        cp "$f" "$f.bak"
        info "Backup created: $f.bak"
    fi
}

restore_file() {
    local f="$1"
    if [ -f "$f.bak" ]; then
        cp "$f.bak" "$f"
        ok "Restored: $f"
    else
        warn "No backup found for: $f"
    fi
}

git_config_add() {
    local key="$1" val="$2"
    if ! git config --global "$key" >/dev/null 2>&1; then
        git config --global "$key" "$val"
        ok "git config --global $key = $val"
    else
        existing=$(git config --global "$key")
        if [ "$existing" != "$val" ]; then
            git config --global "$key" "$val"
            ok "git config --global $key updated to $val"
        else
            info "git config $key already set correctly"
        fi
    fi
}

# ---------------------------------------------------------------------------
# Status — show current mirrors
# ---------------------------------------------------------------------------
show_status() {
    echo "=== Current Mirror Configuration ==="
    echo ""
    echo "GitHub proxy (git):"
    git config --global --get-regexp 'url\.' 2>/dev/null || echo "  (none set)"
    echo ""
    echo "GitHub CLI (gh) proxy:"
    gh config get http_proxy 2>/dev/null || echo "  (none set)"
    echo ""
    echo "PyPI mirror:"
    if [ -f ~/.config/pip/pip.conf ]; then
        grep -E "index-url|trusted-host" ~/.config/pip/pip.conf 2>/dev/null || echo "  (none set)"
    else
        echo "  (none set)"
    fi
    echo ""
    echo "npm registry:"
    npm config get registry 2>/dev/null || echo "  (none set)"
    echo ""
    echo "curl proxy (~/.curlrc):"
    if [ -f ~/.curlrc ]; then
        cat ~/.curlrc
    else
        echo "  (none set)"
    fi
    echo ""
    echo "Hermes env (~/.hermes/.env):"
    if [ -f ~/.hermes/.env ]; then
        grep -E "PROXY|proxy|MIRROR|mirror" ~/.hermes/.env 2>/dev/null || echo "  (none set)"
    else
        echo "  (none set)"
    fi
}

# ---------------------------------------------------------------------------
# Apply — set fastest mirrors
# ---------------------------------------------------------------------------
apply_mirrors() {
    info "Detecting fastest mirrors..."
    
    # Run test script to get rankings
    if [ -f "$SCRIPT_DIR/test-mirrors.sh" ]; then
        bash "$SCRIPT_DIR/test-mirrors.sh" >/tmp/hermes-mirror-test.log 2>&1 || true
    fi
    
    # Default choices (will be overridden if test script produced results)
    GH_PROXY="https://ghfast.top"
    PYPI_URL="https://mirrors.aliyun.com/pypi/simple/"
    NPM_REGISTRY="https://registry.npmmirror.com/"
    
    # Parse test results if available
    if [ -f /tmp/hermes-mirror-test.log ]; then
        best_gh=$(grep "Fastest GitHub mirror:" /tmp/hermes-mirror-test.log | awk '{print $4}' | tr -d ',' || echo "ghfast.top")
        best_pypi=$(grep "Fastest PyPI mirror:" /tmp/hermes-mirror-test.log | awk '{print $4}' | tr -d ',' || echo "aliyun")
        best_npm=$(grep "Fastest npm registry:" /tmp/hermes-mirror-test.log | awk '{print $4}' | tr -d ',' || echo "npmmirror")
        
        # Map labels to URLs
        case "$best_gh" in
            ghfast.top) GH_PROXY="https://ghfast.top" ;;
            ghproxy.com) GH_PROXY="https://ghproxy.com" ;;
            mirror.ghproxy.com) GH_PROXY="https://mirror.ghproxy.com" ;;
            github.moeyy.xyz) GH_PROXY="https://github.moeyy.xyz" ;;
            *) GH_PROXY="https://ghfast.top" ;;
        esac
        
        case "$best_pypi" in
            aliyun) PYPI_URL="https://mirrors.aliyun.com/pypi/simple/" ;;
            tsinghua) PYPI_URL="https://pypi.tuna.tsinghua.edu.cn/simple/" ;;
            tencent) PYPI_URL="https://mirrors.cloud.tencent.com/pypi/simple/" ;;
            *) PYPI_URL="https://mirrors.aliyun.com/pypi/simple/" ;;
        esac
        
        case "$best_npm" in
            npmmirror) NPM_REGISTRY="https://registry.npmmirror.com/" ;;
            *) NPM_REGISTRY="https://registry.npmmirror.com/" ;;
        esac
    fi
    
    ok "Chosen mirrors:"
    echo "  GitHub proxy: $GH_PROXY"
    echo "  PyPI mirror:  $PYPI_URL"
    echo "  npm registry: $NPM_REGISTRY"
    echo ""
    
    # -----------------------------------------------------------------------
    # 1. Git configuration
    # -----------------------------------------------------------------------
    info "Configuring git mirrors..."
    backup_file ~/.gitconfig
    
    # Use url.insteadOf to rewrite GitHub URLs
    git_config_add "url.${GH_PROXY}/https://github.com/.insteadOf" "https://github.com/"
    git_config_add "url.${GH_PROXY}/https://raw.githubusercontent.com/.insteadOf" "https://raw.githubusercontent.com/"
    
    # Also rewrite git@github.com SSH URLs to HTTPS via proxy
    git_config_add "url.${GH_PROXY}/https://github.com/.insteadOf" "git@github.com:"
    
    ok "Git configured"
    
    # -----------------------------------------------------------------------
    # 2. GitHub CLI (gh) configuration
    # -----------------------------------------------------------------------
    info "Configuring GitHub CLI..."
    if command -v gh >/dev/null 2>&1; then
        gh config set http_proxy "$GH_PROXY" 2>/dev/null || true
        # Set git protocol to https (safer with proxies)
        gh config set git_protocol https 2>/dev/null || true
        ok "gh CLI configured"
    else
        warn "gh CLI not found, skipping"
    fi
    
    # -----------------------------------------------------------------------
    # 3. PyPI / pip configuration
    # -----------------------------------------------------------------------
    info "Configuring PyPI mirror..."
    mkdir -p ~/.config/pip
    backup_file ~/.config/pip/pip.conf
    
    cat > ~/.config/pip/pip.conf << EOF
[global]
index-url = ${PYPI_URL}
trusted-host = $(echo "$PYPI_URL" | awk -F/ '{print $3}')
timeout = 60
retries = 3
EOF
    ok "pip configured: $PYPI_URL"
    
    # -----------------------------------------------------------------------
    # 4. npm configuration
    # -----------------------------------------------------------------------
    info "Configuring npm registry..."
    backup_file ~/.npmrc
    npm config set registry "$NPM_REGISTRY" 2>/dev/null || {
        # Fallback: write directly if npm not installed
        echo "registry=${NPM_REGISTRY}" >> ~/.npmrc
    }
    ok "npm configured: $NPM_REGISTRY"
    
    # -----------------------------------------------------------------------
    # 5. curl proxy (optional, for scripts that use curl directly)
    # -----------------------------------------------------------------------
    info "Configuring curl..."
    backup_file ~/.curlrc
    if [ ! -f ~/.curlrc ] || ! grep -q "proxy" ~/.curlrc 2>/dev/null; then
        echo "# Hermes Network Accelerator — auto-generated" >> ~/.curlrc
        echo "# proxy = http://127.0.0.1:7890  # Uncomment if you use a local proxy" >> ~/.curlrc
        info "curlrc updated (commented proxy line added)"
    fi
    
    # -----------------------------------------------------------------------
    # 6. Hermes-specific env vars
    # -----------------------------------------------------------------------
    info "Configuring Hermes environment..."
    HERMES_ENV="$HOME/.hermes/.env"
    if [ -f "$HERMES_ENV" ]; then
        backup_file "$HERMES_ENV"
    fi
    
    # Append proxy env vars if not already present
    if ! grep -q "HTTPS_PROXY" "$HERMES_ENV" 2>/dev/null; then
        cat >> "$HERMES_ENV" << 'EOF'

# Hermes Network Accelerator — proxy settings
# Uncomment the line below if you have a local proxy (Clash/V2Ray/etc.)
# HTTPS_PROXY=http://127.0.0.1:7890
# HTTP_PROXY=http://127.0.0.1:7890
# ALL_PROXY=socks5://127.0.0.1:7890
EOF
        ok "Hermes .env updated"
    else
        info "Hermes .env already has proxy vars"
    fi
    
    echo ""
    ok "All mirrors configured!"
    echo ""
    echo "Quick verification:"
    echo "  gh repo clone chen05321/jarvis-memory-hermes /tmp/test-clone -- --depth 1"
    echo "  pip install requests --dry-run"
    echo "  npm info react"
}

# ---------------------------------------------------------------------------
# Restore — rollback to .bak files
# ---------------------------------------------------------------------------
restore_mirrors() {
    info "Restoring original configurations..."
    restore_file ~/.gitconfig
    restore_file ~/.config/pip/pip.conf
    restore_file ~/.npmrc
    restore_file ~/.curlrc
    restore_file ~/.hermes/.env
    ok "Restoration complete"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
case "$MODE" in
    --apply)
        apply_mirrors
        ;;
    --restore)
        restore_mirrors
        ;;
    --status|*)
        show_status
        ;;
esac
