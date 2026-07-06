# wsl-proxy-px

**Transparent proxy for WSL2.** Any command auto-proxied when Clash is on. Zero config. Zero prefix.

[中文文档](README.zh-CN.md)

---

## Problem

You're in WSL2 (China). You have Clash running on Windows at `127.0.0.1:7890`. You need to access GitHub, HuggingFace, npm, pip, etc.

Current solutions:
- `proxy git push` — works, but you have to **remember** every time
- `export http_proxy=...` — breaks Hermes, breaks domestic services
- Git config per-domain — doesn't scale, doesn't cover pip/npm/curl

**None of these are automatic.**

## Solution

wsl-proxy-px installs transparent wrappers for your commands. You run `git push` normally — the wrapper detects Clash and applies proxy automatically.

```bash
# Before wsl-proxy-px:
git push                                    # timeout
proxy git push                              # works, but you must remember

# After wsl-proxy-px:
git push                                    # auto-proxied when Clash is on
                                            # direct connection when Clash is off
```

## Install

```bash
git clone https://github.com/FSWei/wsl-proxy-px.git
cd wsl-proxy-px
./install.sh
```

Restart your shell. Done.

## How It Works

```
You run: git push
    ↓
~/.local/share/px/bin/git (wrapper) intercepts
    ↓ 1-second TCP check: is 127.0.0.1:7890 listening?
    ↓
    YES → exec env https_proxy=... /usr/bin/git push
    NO  → exec /usr/bin/git push
```

**Key properties:**
- **Transparent**: you call commands normally, no prefix needed
- **Safe**: when Clash is off, commands run directly (no broken proxy)
- **Fast**: 1-second detection timeout; sub-millisecond when Clash is on
- **Configurable**: edit `commands.conf` to add/remove commands
- **No global env vars**: proxy is set per-command, not system-wide
- **No daemon**: no background process, no systemd service

## Configuration

### Environment Variables

```bash
export PX_PROXY_HOST=127.0.0.1    # proxy host (default: 127.0.0.1)
export PX_PROXY_PORT=7890         # proxy port (default: 7890)
export PX_DETECT_TIMEOUT=1        # detection timeout in seconds (default: 1)
```

### Commands

Edit `commands.conf` to add or remove commands:

```bash
# Add a new command
echo "gh" >> commands.conf
./install.sh

# Remove a command
# Delete the line from commands.conf, then:
rm ~/.local/share/px/bin/gh
```

### No-Proxy List

The default no-proxy list excludes Chinese services:
```
localhost,127.0.0.1,::1,10.0.0.0/8,192.168.0.0/16,172.16.0.0/12,
.aliyuncs.com,.cn,.feishu.cn,.larksuite.com,.internal
```

Override via `PX_NO_PROXY` env var.

## Uninstall

```bash
cd wsl-proxy-px
./install.sh --uninstall
```

## Requirements

- WSL2 with **mirrored networking mode** (see below)
- A proxy on Windows (Clash, v2ray, etc.) listening on `127.0.0.1:7890`
- `bash` (comes with all WSL2 distros)

### WSL2 Mirrored Mode (required)

wsl-proxy-px detects the proxy at `127.0.0.1:7890`. This only works when WSL2 uses **mirrored networking mode**, where WSL and Windows share the same network stack.

Check your mode:
```bash
# In PowerShell (Windows):
wsl --list --verbose
# NetworkingMode should be "mirrored" in your .wslconfig
```

Enable mirrored mode — create or edit `%USERPROFILE%\.wslconfig`:
```ini
[wsl2]
networkingMode=mirrored
```

Then restart WSL: `wsl --shutdown` in PowerShell.

**Why mirrored?** In NAT mode, `127.0.0.1` inside WSL points to WSL itself, not Windows. You'd need the Windows host IP instead, which changes across machines. Mirrored mode makes `127.0.0.1` always reach Windows — the foundation that makes transparent proxy work.

## Use Cases

### AI Agent (Hermes, Claude Code, Cursor, etc.)

AI coding agents run `git push`, `pip install`, `npm install` etc. automatically. They **can't remember** to add `proxy` prefixes — it's a prompt-level rule that gets ignored ~30% of the time.

With wsl-proxy-px, the agent calls commands normally and they just work:

```
Agent: git push origin main
  → px-dispatch detects Clash → proxy applied → success

Agent: pip install transformers
  → px-dispatch detects Clash → proxy applied → success

Agent: curl https://api.github.com/repos/...
  → px-dispatch detects Clash → proxy applied → success
```

No agent configuration needed. No skill/prompt rules needed. It's transparent.

### Daily Development

```bash
git clone https://github.com/numpy/numpy.git    # auto-proxied
pip install -r requirements.txt                   # auto-proxied
npm install                                       # auto-proxied
docker pull python:3.12                           # auto-proxied
curl https://huggingface.co/api/models            # auto-proxied
```

### CI/CD Scripts

Scripts that run in WSL2 don't need proxy logic baked in. Just install wsl-proxy-px on the runner and all network commands work automatically.

### Classroom / Team Setup

One-time install on WSL2 machines. Students/developers don't need to configure proxy per-tool. Works with any proxy software (Clash, v2ray, Shadowsocks, etc.).

## FAQ

**Q: Will this break Hermes?**
A: No. The wrappers only set proxy env vars for the specific subprocess. Hermes's own network calls are not affected.

**Q: What if I don't have Clash running?**
A: Commands run directly without proxy. The 1-second detection timeout is the only overhead.

**Q: Can I use this with a proxy on a different port?**
A: Yes: `export PX_PROXY_PORT=1080` before running `install.sh`.

**Q: Can I use this with a proxy on a different machine?**
A: Yes: `export PX_PROXY_HOST=192.168.1.100` before running `install.sh`.

**Q: Does this work with SSH URLs (git@github.com:...)?**
A: No. HTTP proxy only works with HTTPS URLs. Use `git remote set-url origin https://github.com/...` for proxied repos.

## License

MIT
