# hermes-network-accelerator

Speed up Hermes Agent skill installations by auto-configuring the fastest mirrors for GitHub, PyPI, and npm.

## Problem

Hermes downloads skills from GitHub/ClawHub/skills.sh, and many skills internally run `pip install` or `npm install`. In regions with slow GitHub/PyPI/npm connectivity (e.g. China mainland), this can take **minutes per skill** or outright fail with timeouts.

## Solution

One skill that:
1. **Detects your region** — pings Baidu vs Google
2. **Speed-tests mirrors** — 5 GitHub proxies, 3 PyPI mirrors, 2 npm registries
3. **Picks the fastest** for each tool
4. **Writes configs safely** — with automatic `.bak` backups
5. **Covers everything Hermes touches** — git, gh, pip, npm, curl, and Hermes own `.env`

## Install

```bash
hermes skills install https://github.com/chen05321/hermes-network-accelerator
```

Or clone manually:
```bash
git clone https://github.com/chen05321/hermes-network-accelerator.git ~/.hermes/skills/hermes-network-accelerator
```

## Usage

### Run the accelerator

```bash
/hermes-network-accelerator
# or
bash ~/.hermes/skills/hermes-network-accelerator/scripts/configure-mirrors.sh --apply
```

### Just test (don't change anything)

```bash
bash scripts/test-mirrors.sh
```

### Check current config

```bash
bash scripts/configure-mirrors.sh --status
```

### Rollback

```bash
bash scripts/configure-mirrors.sh --restore
```

## What it configures

| Tool | Config file | What changes |
|------|-------------|-------------|
| **git** | `~/.gitconfig` | `url.<proxy>.insteadOf` for GitHub/Raw URLs |
| **gh CLI** | `~/.config/gh/config.yml` | `http_proxy` setting |
| **pip** | `~/.config/pip/pip.conf` | `index-url` → fastest mirror |
| **npm** | `~/.npmrc` | `registry` → fastest mirror |
| **curl** | `~/.curlrc` | Commented proxy template |
| **Hermes** | `~/.hermes/.env` | Proxy env var templates |

## Supported Platforms

- macOS (bash/zsh)
- Linux (bash/zsh)
- Windows (Git Bash / WSL) — PowerShell script coming soon

## License

MIT
