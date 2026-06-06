---
name: hermes-network-accelerator
description: "Auto-detect network region and configure fastest mirrors for GitHub, PyPI, npm, and Docker. One-shot setup for Hermes skill installs."
version: 1.0.0
author: chen05321
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [network, proxy, mirror, speed, github, pip, npm, china, setup]
    category: devops
---

# Network Accelerator — One-Shot Mirror Setup for Hermes

Installs skills too slowly? `pip install` hangs? `gh repo clone` times out? This skill diagnoses your network and automatically switches every tool to its fastest available mirror.

## When to Use

- Before installing skills from GitHub/ClawHub/skills.sh when downloads are slow
- After moving to a new region (e.g. China mainland → needs mirrors)
- When `npm install`, `pip install`, or `gh` commands stall
- When you see "Connection timed out" during Hermes setup

## Prerequisites

- `bash` or `zsh` (macOS / Linux) or PowerShell (Windows)
- `curl` for mirror speed tests
- Write access to `~/.gitconfig`, `~/.config/pip/pip.conf`, `~/.npmrc`

## How to Run

### One-command setup (recommended)

```bash
hermes skills install https://github.com/chen05321/hermes-network-accelerator
/hermes-network-accelerator
```

Or run the underlying script directly:

```bash
bash ~/.hermes/skills/hermes-network-accelerator/scripts/configure-mirrors.sh
```

### What it does

1. **Geolocation check** — detects if you are in China mainland (by pinging Baidu vs Google)
2. **Mirror speed test** — tests 5 GitHub proxies, 3 PyPI mirrors, 2 npm registries
3. **Picks the winner** — fastest mirror for each tool
4. **Writes configs** — safe, idempotent edits to:
   - `~/.gitconfig` (GitHub URL rewrite + gh proxy)
   - `~/.config/pip/pip.conf` (PyPI index)
   - `~/.npmrc` (npm registry)
   - `~/.curlrc` (curl proxy, optional)
   - `~/.hermes/.env` (Hermes-specific env vars)
5. **Backs up originals** — saves `.bak` files so you can rollback

## Procedure

### Step 1 — Run the diagnosis

```bash
bash scripts/test-mirrors.sh
```

This prints a speed-ranking table. Example output:

```
GitHub mirrors:
  1. ghfast.top          120ms  ✓
  2. ghproxy.com         450ms  ✓
  3. mirror.ghproxy.com  890ms  ✓
  4. direct (github.com)  timeout

PyPI mirrors:
  1. aliyun       85ms   ✓
  2. tsinghua     110ms  ✓
  3. direct       2100ms

npm registries:
  1. npmmirror   95ms   ✓
  2. direct      1800ms
```

### Step 2 — Apply the fastest mirrors

```bash
bash scripts/configure-mirrors.sh --apply
```

### Step 3 — Verify

```bash
gh repo clone chen05321/jarvis-memory-hermes /tmp/test-clone -- --depth 1
pip install requests --dry-run
npm info react
```

All should complete in < 5 seconds.

## Quick Reference

| Command | Action |
|---------|--------|
| `bash scripts/test-mirrors.sh` | Test all mirrors, don't change anything |
| `bash scripts/configure-mirrors.sh --apply` | Apply fastest mirrors |
| `bash scripts/configure-mirrors.sh --restore` | Rollback to `.bak` files |
| `bash scripts/configure-mirrors.sh --status` | Show current mirror config |

## Pitfalls

1. **VPN users** — if you already use a global VPN, this skill may downgrade you to a slower mirror. Run `--status` first; if direct GitHub is < 300ms, skip this skill.
2. **Corp networks** — some corporate proxies block `*.top` domains. If `ghfast.top` fails, the script falls back to `ghproxy.com`.
3. **Windows** — the `.sh` scripts require Git Bash or WSL. Native PowerShell script (`scripts/configure-mirrors.ps1`) is provided as fallback.
4. **Idempotency** — running `--apply` twice is safe; it overwrites the same config keys, it does not append duplicates.
5. **Hermes restart** — after changing `~/.hermes/.env`, restart the Hermes gateway/desktop for env vars to take effect in new sessions.

## Verification

After setup, this command should complete in under 3 seconds:

```bash
gh repo clone NousResearch/hermes-agent /tmp/hermes-test -- --depth 1
```

If it hangs, run `--restore` and investigate your base network.

## Rollback

```bash
bash scripts/configure-mirrors.sh --restore
```

This restores:
- `~/.gitconfig.bak` → `~/.gitconfig`
- `~/.config/pip/pip.conf.bak` → `~/.config/pip/pip.conf`
- `~/.npmrc.bak` → `~/.npmrc`
- `~/.curlrc.bak` → `~/.curlrc` (if existed)
