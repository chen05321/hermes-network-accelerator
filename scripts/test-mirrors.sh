#!/usr/bin/env bash
# test-mirrors.sh — speed-test popular mirrors without changing anything.
# Usage: bash scripts/test-mirrors.sh

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

CURL_TIMEOUT=5
MAX_TIME=10

echo "=== Hermes Network Accelerator — Mirror Speed Test ==="
echo ""

# ---------------------------------------------------------------------------
# Helper: time a curl HEAD request
# ---------------------------------------------------------------------------
time_mirror() {
    local url="$1"
    local label="${2:-$url}"
    local start end elapsed_ms status
    start=$(date +%s%N 2>/dev/null || echo "$(date +%s)000000000")
    status=$(curl -o /dev/null -s -w "%{http_code}" --max-time "$MAX_TIME" "$url" 2>/dev/null || echo "000")
    end=$(date +%s%N 2>/dev/null || echo "$(date +%s)000000000")
    elapsed_ms=$(( (end - start) / 1000000 ))
    if [ "$status" = "200" ] || [ "$status" = "301" ] || [ "$status" = "302" ]; then
        printf "  ${GREEN}✓${NC} %-25s %5dms  (HTTP %s)\n" "$label" "$elapsed_ms" "$status"
        echo "$elapsed_ms"
    else
        printf "  ${RED}✗${NC} %-25s %5s    (HTTP %s)\n" "$label" "timeout" "$status"
        echo "99999"
    fi
}

# ---------------------------------------------------------------------------
# 1. Detect region
# ---------------------------------------------------------------------------
echo "→ Detecting region..."
CHINA_PING=$(ping -c 1 -W 2 www.baidu.com 2>/dev/null | grep "time=" | awk -F'time=' '{print $2}' | awk '{print $1}' | sed 's/ms//' || echo "9999")
US_PING=$(ping -c 1 -W 2 www.google.com 2>/dev/null | grep "time=" | awk -F'time=' '{print $2}' | awk '{print $1}' | sed 's/ms//' || echo "9999")

if [ "$CHINA_PING" != "9999" ] && [ "$US_PING" = "9999" ]; then
    echo "  Region: China mainland (Google blocked, Baidu reachable)"
    REGION="china"
elif [ "$CHINA_PING" != "9999" ] && [ "$US_PING" != "9999" ]; then
    if [ "$(echo "$CHINA_PING < $US_PING" | bc 2>/dev/null || echo "0")" = "1" ]; then
        echo "  Region: China mainland (Baidu faster than Google)"
        REGION="china"
    else
        echo "  Region: Global (Google faster)"
        REGION="global"
    fi
else
    echo "  Region: Unknown (will test all mirrors)"
    REGION="unknown"
fi
echo ""

# ---------------------------------------------------------------------------
# 2. GitHub mirrors
# ---------------------------------------------------------------------------
echo "→ Testing GitHub mirrors..."
declare -a GH_MIRRORS=(
    "https://github.com|direct"
    "https://ghfast.top/https://github.com|ghfast.top"
    "https://ghproxy.com/https://github.com|ghproxy.com"
    "https://mirror.ghproxy.com/https://github.com|mirror.ghproxy.com"
    "https://github.moeyy.xyz/https://github.com|github.moeyy.xyz"
)

GH_RESULTS=()
for entry in "${GH_MIRRORS[@]}"; do
    IFS='|' read -r url label <<< "$entry"
    ms=$(time_mirror "$url" "$label")
    GH_RESULTS+=("$ms|$label|$url")
done

echo ""

# ---------------------------------------------------------------------------
# 3. PyPI mirrors
# ---------------------------------------------------------------------------
echo "→ Testing PyPI mirrors..."
declare -a PYPI_MIRRORS=(
    "https://pypi.org/simple/|direct"
    "https://mirrors.aliyun.com/pypi/simple/|aliyun"
    "https://pypi.tuna.tsinghua.edu.cn/simple/|tsinghua"
    "https://mirrors.cloud.tencent.com/pypi/simple/|tencent"
)

PYPI_RESULTS=()
for entry in "${PYPI_MIRRORS[@]}"; do
    IFS='|' read -r url label <<< "$entry"
    ms=$(time_mirror "$url" "$label")
    PYPI_RESULTS+=("$ms|$label|$url")
done

echo ""

# ---------------------------------------------------------------------------
# 4. npm registries
# ---------------------------------------------------------------------------
echo "→ Testing npm registries..."
declare -a NPM_MIRRORS=(
    "https://registry.npmjs.org/|direct"
    "https://registry.npmmirror.com/|npmmirror"
    "https://registry.npmmirror.com/|tencent-npm"
)

NPM_RESULTS=()
for entry in "${NPM_MIRRORS[@]}"; do
    IFS='|' read -r url label <<< "$entry"
    ms=$(time_mirror "$url" "$label")
    NPM_RESULTS+=("$ms|$label|$url")
done

echo ""

# ---------------------------------------------------------------------------
# 5. Summary
# ---------------------------------------------------------------------------
echo "=== Summary ==="
echo ""

fastest_gh=$(printf '%s\n' "${GH_RESULTS[@]}" | sort -t'|' -k1 -n | head -1)
echo "Fastest GitHub mirror: $(echo "$fastest_gh" | cut -d'|' -f2) ($(echo "$fastest_gh" | cut -d'|' -f1)ms)"

fastest_pypi=$(printf '%s\n' "${PYPI_RESULTS[@]}" | sort -t'|' -k1 -n | head -1)
echo "Fastest PyPI mirror:  $(echo "$fastest_pypi" | cut -d'|' -f2) ($(echo "$fastest_pypi" | cut -d'|' -f1)ms)"

fastest_npm=$(printf '%s\n' "${NPM_RESULTS[@]}" | sort -t'|' -k1 -n | head -1)
echo "Fastest npm registry: $(echo "$fastest_npm" | cut -d'|' -f2) ($(echo "$fastest_npm" | cut -d'|' -f1)ms)"

echo ""
if [ "$(echo "$fastest_gh" | cut -d'|' -f1)" -lt 500 ] && [ "$(echo "$fastest_pypi" | cut -d'|' -f1)" -lt 500 ]; then
    echo "${GREEN}Network looks healthy.${NC} If installs are still slow, the bottleneck may be skill-specific (large model downloads, etc.)."
else
    echo "${YELLOW}Network is slow. Run 'configure-mirrors.sh --apply' to switch to fastest mirrors.${NC}"
fi
