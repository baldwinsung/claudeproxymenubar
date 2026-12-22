#!/bin/sh
# Install or upgrade ClaudeProxyMenuBar on macOS.
#   curl -fsSL https://raw.githubusercontent.com/baldwinsung/claudeproxymenubar/main/install.sh | sh -s -- <node> [<node>...]
# Set VERSION=v1.N to install one release you have checked. Node addresses are
# saved on this Mac only; leave them out to keep the saved list.
set -eu

main() {
    repo=baldwinsung/claudeproxymenubar
    name=ClaudeProxyMenuBar
    [ "$(uname -s)" = Darwin ] || { echo "macOS only" >&2; exit 1; }

    if [ -n "${VERSION:-}" ]; then base="https://github.com/$repo/releases/download/$VERSION"
    else base="https://github.com/$repo/releases/latest/download"; fi

    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT
    curl -fsSL -o "$work/$name.zip" "$base/$name.zip"
    curl -fsSL -o "$work/$name.zip.sha256" "$base/$name.zip.sha256"
    (cd "$work" && shasum -a 256 -c "$name.zip.sha256")

    pkill -x "$name" 2>/dev/null || true
    mkdir -p "$HOME/Applications"
    rm -rf "$HOME/Applications/$name.app"
    ditto -x -k "$work/$name.zip" "$HOME/Applications"
    xattr -dr com.apple.quarantine "$HOME/Applications/$name.app" 2>/dev/null || true

    conf="$HOME/.config/claudeproxymenubar"
    mkdir -p "$conf" "$HOME/.ssh"
    [ $# -eq 0 ] || printf '%s\n' "$@" > "$conf/nodes"
    if [ ! -f "$HOME/.ssh/claude-gate" ]; then
        ssh-keygen -q -t ed25519 -f "$HOME/.ssh/claude-gate" -N ''
        echo "New key. Add this to killswitch on each proxy node (see README):"
        cat "$HOME/.ssh/claude-gate.pub"
    fi
    open "$HOME/Applications/$name.app"
    echo "Installed. Look for 'Claude' in the menu bar."
}
main "$@"
