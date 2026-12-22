#!/bin/sh
# Point Claude Code at your squid proxy. Run on Claude's machine (Linux or macOS):
#   curl -fsSL https://raw.githubusercontent.com/baldwinsung/claudeproxymenubar/main/claude-proxy.sh |
#     sudo sh -s -- http://<proxy>:3128 [<no-proxy list>]
# Writes a root-owned managed settings drop-in, which user and project settings
# can't override. Undo by deleting that one file.
set -eu

main() {
    url=${1:-} noproxy=${2:-localhost,127.0.0.1}
    case "$url" in http://?*|https://?*) ;; *) echo "usage: claude-proxy.sh http://<proxy>:3128 [<no-proxy list>]" >&2; exit 2 ;; esac
    case "$url$noproxy" in *[!A-Za-z0-9.:/,_*-]*) echo "claude-proxy: unexpected character" >&2; exit 2 ;; esac
    [ "$(id -u)" -eq 0 ] || { echo "claude-proxy: run with sudo" >&2; exit 1; }

    case "$(uname -s)" in
        Darwin) dir="/Library/Application Support/ClaudeCode/managed-settings.d" ;;
        *) dir=/etc/claude-code/managed-settings.d ;;
    esac
    file="$dir/50-proxy.json"
    umask 022
    mkdir -p "$dir"
    cat > "$file" <<JSON
{
  "env": {
    "HTTPS_PROXY": "$url",
    "HTTP_PROXY": "$url",
    "NO_PROXY": "$noproxy"
  }
}
JSON
    echo "Wrote $file. Restart Claude Code, then check the proxy line in /status."
}
main "$@"
