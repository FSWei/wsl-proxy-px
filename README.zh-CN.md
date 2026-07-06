# wsl-proxy-px

**WSL2 透明代理。** Clash 开着就自动走代理，关了就直连。零配置，零前缀。

[English](README.md)

---

## 问题

你在 WSL2（国内），Windows 上开着 Clash（`127.0.0.1:7890`）。需要访问 GitHub、HuggingFace、npm、pip 等。

现有方案：
- `proxy git push` — 能用，但每次都要**记得**加前缀
- `export http_proxy=...` — 会搞崩 Hermes，会污染国内服务
- Git 按域名配代理 — 不通用，覆盖不了 pip/npm/curl

**没有一个是自动的。**

## 解决方案

wsl-proxy-px 给常用命令安装透明包装器。你正常执行 `git push`——包装器自动检测 Clash 并决定是否走代理。

```bash
# 安装前：
git push                    # 超时
proxy git push              # 能用，但你得记得

# 安装后：
git push                    # Clash 开 → 自动走代理
                            # Clash 关 → 直接连接
```

## 安装

```bash
git clone https://github.com/FSWei/wsl-proxy-px.git
cd wsl-proxy-px
./install.sh
```

重启 shell。搞定。

## 工作原理

```
你执行：git push
    ↓
~/.local/share/px/bin/git（包装器）拦截
    ↓ 1 秒 TCP 检测：127.0.0.1:7890 是否在监听？
    ↓
    是 → exec env https_proxy=... /usr/bin/git push
    否 → exec /usr/bin/git push
```

**核心特性：**
- **透明**：正常调命令，不需要加前缀
- **安全**：Clash 关了就直连，不会卡住
- **快速**：检测超时 1 秒；Clash 开着时几乎零延迟
- **可配置**：编辑 `commands.conf` 增减命令
- **不污染环境**：代理只对子进程生效，不设全局变量
- **无守护进程**：没有后台服务，没有 systemd

## 配置

### 环境变量

```bash
export PX_PROXY_HOST=127.0.0.1    # 代理地址（默认：127.0.0.1）
export PX_PROXY_PORT=7890         # 代理端口（默认：7890）
export PX_DETECT_TIMEOUT=1        # 检测超时秒数（默认：1）
```

### 命令列表

编辑 `commands.conf` 增减命令：

```bash
# 加一个命令
echo "gh" >> commands.conf
./install.sh

# 删一个命令
# 从 commands.conf 删除对应行，然后：
rm ~/.local/share/px/bin/gh
```

## 卸载

```bash
cd wsl-proxy-px
./install.sh --uninstall
```

## 系统要求

- WSL2 + **镜像网络模式**（见下方）
- Windows 上的代理（Clash、v2ray 等）监听 `127.0.0.1:7890`
- `bash`（WSL2 自带）

### WSL2 镜像网络模式（必须）

wsl-proxy-px 通过 `127.0.0.1:7890` 检测代理。这只有在 WSL2 使用**镜像网络模式（mirrored）**时才有效——WSL 和 Windows 共享网络栈。

检查当前模式：
```powershell
# 在 PowerShell（Windows）中执行：
wsl --list --verbose
# .wslconfig 中 NetworkingMode 应为 "mirrored"
```

开启镜像模式——创建或编辑 `%USERPROFILE%\.wslconfig`：
```ini
[wsl2]
networkingMode=mirrored
```

然后重启 WSL：在 PowerShell 中执行 `wsl --shutdown`。

**为什么必须镜像模式？** NAT 模式下，WSL 内的 `127.0.0.1` 指向 WSL 自身，连不到 Windows。你需要用 Windows 宿主 IP，但这个 IP 在不同机器上会变。镜像模式让 `127.0.0.1` 始终能到达 Windows——这是透明代理的基础。

## 使用场景

### AI Agent（Hermes、Claude Code、Cursor 等）

AI 编程 Agent 自动执行 `git push`、`pip install`、`npm install` 等命令。它们**记不住**加 `proxy` 前缀——这是提示词级别的规则，大约 30% 的情况会被忽略。

安装 wsl-proxy-px 后，Agent 正常调命令就能自动走代理：

```
Agent: git push origin main
  → px-dispatch 检测到 Clash → 自动走代理 → 成功

Agent: pip install transformers
  → px-dispatch 检测到 Clash → 自动走代理 → 成功

Agent: curl https://api.github.com/repos/...
  → px-dispatch 检测到 Clash → 自动走代理 → 成功
```

不需要配置 Agent。不需要写 skill/提示词规则。完全透明。

### 日常开发

```bash
git clone https://github.com/numpy/numpy.git    # 自动走代理
pip install -r requirements.txt                   # 自动走代理
npm install                                       # 自动走代理
docker pull python:3.12                           # 自动走代理
curl https://huggingface.co/api/models            # 自动走代理
```

### CI/CD 脚本

WSL2 上跑的脚本不需要内置代理逻辑。装一次 wsl-proxy-px，所有网络命令自动生效。

### 团队/教室部署

WSL2 机器上装一次，所有人不用单独配代理。支持任何代理软件（Clash、v2ray、Shadowsocks 等）。

## 常见问题

**Q: 会影响 Hermes 吗？**
A: 不会。包装器只给特定子进程设代理环境变量。Hermes 自己的网络调用不受影响。

**Q: Clash 没开会怎样？**
A: 命令直接连接，不走代理。唯一的开销是 1 秒检测超时。

**Q: 代理不在 7890 端口怎么办？**
A: 安装前设环境变量：`export PX_PROXY_PORT=1080`

**Q: SSH URL（git@github.com:...）能走代理吗？**
A: 不能。HTTP 代理只支持 HTTPS URL。用 `git remote set-url origin https://github.com/...` 切换。

## 许可证

MIT
