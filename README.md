<p align="center">
  <img src="screenshots/banner.png" alt="ClaudeProxyMenuBar: a kill switch for Claude Code, in your Mac menu bar" width="100%">
</p>

<div align="center">

[![Release](https://img.shields.io/github/v/release/baldwinsung/claudeproxymenubar?color=2f6fde)](https://github.com/baldwinsung/claudeproxymenubar/releases/latest)
[![Build](https://github.com/baldwinsung/claudeproxymenubar/actions/workflows/build.yml/badge.svg)](https://github.com/baldwinsung/claudeproxymenubar/actions/workflows/build.yml)
![macOS 13+](https://img.shields.io/badge/macOS-13%2B-000000?logo=apple)
![Universal](https://img.shields.io/badge/universal-Apple%20silicon%20%2B%20Intel-555555)
![squid on Alpine](https://img.shields.io/badge/proxy-squid%20on%20Alpine-0d597f?logo=alpinelinux&logoColor=white)
[![MIT](https://img.shields.io/badge/license-MIT-32d74b)](LICENSE)

</div>

One click blocks Claude Code at your squid proxies, another lets it back.
It only holds if Claude's machine has no other route out, and no login on the
proxies or anything that manages them.

<div align="center">
<img src="screenshots/claudeproxymenubar.png" width="620" alt="Mock-up of the menu: each proxy node's state, Block Claude, Allow Claude, Refresh, Quit">
<br><br>
<img src="screenshots/states.png" width="620" alt="Allowed, blocked, and warning states in the menu bar">
<br><br>
<img src="screenshots/confirm.png" width="620" alt="Mock-up of the confirmation shown before allowing Claude back">
<br>
<sub>Mock-ups with made-up node names.</sub>
</div>

## Install

**1. On the Mac**

```sh
curl -fsSL https://raw.githubusercontent.com/baldwinsung/claudeproxymenubar/main/install.sh | sh -s -- <node1> <node2>
```

Installs the app, saves the node list, makes the SSH key if missing, records each
node's host key (ssh asks you to confirm the fingerprint) and prints the command
for step 2 with your public key filled in.

**2. On each proxy node**, one at a time (needs `squid` and `sudo`):

```sh
wget -qO- https://raw.githubusercontent.com/baldwinsung/claudeproxymenubar/main/proxy-install.sh |
  sudo sh -s -- --key '<claude-gate.pub>' --block <subnet> --exempt '<ip> <ip>'
```

`--block` is what gets cut off; `--exempt` lists addresses in it that keep working.
The script adds the `claude-gate` command, a locked-down `killswitch` user, its sudo
rule and a marked block in `squid.conf` (the old file is kept, and restored if squid
rejects the new one). Re-running is safe.

**3. Lock down.** Remove every login Claude's machine has on the proxy nodes. This
depends on your setup, so it is not scripted.

**Read before you pipe.** Step 2 runs as root, and Claude may be able to push to your
repos. Read the scripts, then pin what you checked: use a release tag in the URL
instead of `main`, with `VERSION=v1.N sh` (Mac) or `sudo REF=v1.N sh` (proxy).
There is no auto-update.

## Point Claude Code at the proxy

On Claude's machine (Linux or macOS):

```sh
curl -fsSL https://raw.githubusercontent.com/baldwinsung/claudeproxymenubar/main/claude-proxy.sh |
  sudo sh -s -- http://<proxy>:3128
```

Restart Claude Code and check the proxy line in `/status`. A second argument
replaces the `NO_PROXY` list (default `localhost,127.0.0.1`). The script writes
`50-proxy.json` in Claude Code's root-owned
[managed settings](https://code.claude.com/docs/en/managed-settings) drop-in folder:

```json
{
  "env": {
    "HTTPS_PROXY": "http://<proxy>:3128",
    "HTTP_PROXY": "http://<proxy>:3128",
    "NO_PROXY": "localhost,127.0.0.1"
  }
}
```

- **This setting is not the lock.** It tells Claude Code where to go; other
  programs, and anything that unsets the variables, can ignore it. Your firewall
  must block every route out from Claude's machine except the proxy. If Claude's
  user has `sudo` there, it can also edit this file.
- **Other tools** (git, curl, package managers) need their own proxy settings.
- **Squid must allow** at least `api.anthropic.com`, `claude.ai` and
  `platform.claude.com`; see the
  [full list](https://code.claude.com/docs/en/network-config#network-access-requirements).
- SOCKS proxies are not supported by Claude Code.

## Test

Block from the menu, then from Claude's machine:

```sh
curl -x http://<proxy>:3128 -sI https://api.anthropic.com
```

It must be refused (403). Allow, and it must connect again.

> ⚠️ **Disclaimer:** This software is provided "as is", without warranty of any kind. Use at your own risk. See [LICENSE](LICENSE).

> 🤖 **AI Disclosure:** This project was created with assistance from [Claude](https://claude.ai) by Anthropic.
