# hermes-network-accelerator

**Hermes 网络加速器** — 一键配置最快镜像，让技能安装不再卡死。

[English README](README_EN.md) | 中文主文档

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux%20%7C%20Windows-green.svg)
![Hermes](https://img.shields.io/badge/Hermes%20Agent-compatible-purple.svg)

---

## 问题：为什么 Hermes 装技能这么慢？

用 Hermes 时你是不是经常遇到这些糟心事：

- `hermes skills install xxx` 卡了 **3 分钟** 还没反应
- `pip install` 停在 "Collecting xxx" 不动了
- `gh repo clone` 直接 `Connection timed out`
- 一个技能装了一下午，最后报错

**根本原因**：Hermes 从 GitHub/ClawHub/skills.sh 下载技能，很多技能内部还会调 `pip install` / `npm install`。在国内，GitHub、PyPI、npm 全是境外直连，**不慢才怪**。

---

## 解决：一键自动测速 + 配置最快镜像

这个技能做的事情很简单：

1. **测区域** — ping Baidu vs Google，判断你是否在中国大陆
2. **跑测速** — 自动测试 5 个 GitHub 代理、3 个 PyPI 镜像、2 个 npm 源
3. **选最快的** — 写入配置文件，不用你一个个查教程
4. **自动备份** — 改之前先 `.bak`，一键能回滚
5. **全链路覆盖** — git、gh CLI、pip、npm、curl、Hermes 自己的 `.env` 全搞定

**效果**：装一个技能从 **3 分钟 → 10 秒**。

---

## 安装（2 种方式）

### 方式 1：直接安装（推荐）

```bash
hermes skills install https://github.com/chen05321/hermes-network-accelerator
```

### 方式 2：手动克隆

```bash
git clone https://github.com/chen05321/hermes-network-accelerator.git ~/.hermes/skills/hermes-network-accelerator
```

---

## 用法

### 🚀 一键加速（直接应用最快镜像）

在 Hermes 里直接输入：
```bash
/hermes-network-accelerator
```

或者在终端里跑底层脚本：
```bash
bash ~/.hermes/skills/hermes-network-accelerator/scripts/configure-mirrors.sh --apply
```

### 🧪 只测速不修改（先看看效果）

```bash
bash ~/.hermes/skills/hermes-network-accelerator/scripts/test-mirrors.sh
```

输出示例：
```
GitHub mirrors:
  ✓ ghfast.top           120ms
  ✓ ghproxy.com          450ms
  ✗ direct (github.com)   timeout

PyPI mirrors:
  ✓ aliyun               85ms
  ✓ tsinghua            110ms

npm registries:
  ✓ npmmirror           95ms
```

### 📋 查看当前配置

```bash
bash scripts/configure-mirrors.sh --status
```

### ↩️ 一键回滚（恢复原配置）

```bash
bash scripts/configure-mirrors.sh --restore
```

---

## 它改了你电脑上的什么？

| 工具 | 配置文件 | 改了什么 |
|------|---------|---------|
| **git** | `~/.gitconfig` | GitHub URL 自动重写到最快代理 |
| **gh CLI** | `~/.config/gh/config.yml` | 设置 `http_proxy` |
| **pip** | `~/.config/pip/pip.conf` | `index-url` → 最快 PyPI 镜像 |
| **npm** | `~/.npmrc` | `registry` → 最快 npm 源 |
| **curl** | `~/.curlrc` | 添加代理模板（注释状态，需手动启用） |
| **Hermes** | `~/.hermes/.env` | 代理环境变量模板（注释状态） |

> ⚠️ **安全提示**：每次修改前会自动创建 `.bak` 备份，恢复用 `--restore`。

---

## 谁需要这个？

- [x] 在中国大陆用 Hermes，装技能总超时
- [x] `pip install` 卡在 "Collecting" 不动
- [x] `npm install` 报 `ETIMEDOUT`
- [x] `gh repo clone` 动不动断线
- [x] 刚换到新环境（公司/新城市），之前快的镜像现在慢了
- [x] 不想一个个查教程配代理，想一键搞定

**如果你已经全局挂了 Clash/V2Ray 等代理，且 GitHub 访问正常，这个技能意义不大。** 运行 `--status` 确认 direct GitHub < 300ms 就可以跳过。

---

## 支持平台

- ✅ macOS（bash / zsh）
- ✅ Linux（bash / zsh）
- ⏳ Windows（Git Bash / WSL 可用；PowerShell 脚本 coming soon）

---

## 引流 & 反馈

如果你用了觉得好，可以：

- ⭐ 在 GitHub 点个 Star：`https://github.com/chen05321/hermes-network-accelerator`
- 📕 在小红书/即刻分享你的提速前后对比
- 🐛 遇到 Bug 在 GitHub Issues 反馈

---

## License

MIT — 随意商用、修改、分发。
