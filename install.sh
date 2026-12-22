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
    [ -f "$HOME/.ssh/claude-gate" ] || ssh-keygen -q -t ed25519 -f "$HOME/.ssh/claude-gate" -N ''

    # Record each node's host key; ssh asks you to confirm the fingerprint.
    if [ -s "$conf/nodes" ]; then
        while read -r node <&3; do
            [ -n "$node" ] || continue
            ssh -F /dev/null -i "$HOME/.ssh/claude-gate" -o IdentitiesOnly=yes -o ConnectTimeout=5 \
                -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no \
                "killswitch@$node" status </dev/null || echo "$node: not set up yet (run proxy-install.sh there)"
        done 3< "$conf/nodes"
    else
        echo "No nodes saved. Re-run with: sh -s -- <node1> <node2>"
    fi

    open "$HOME/Applications/$name.app"
    echo "Installed. Look for 'Claude' in the menu bar."
    echo
    echo "On each proxy node (fill in the subnet to block and any exempt addresses):"
    echo "  wget -qO- https://raw.githubusercontent.com/$repo/${VERSION:-main}/proxy-install.sh | sudo sh -s -- --key '$(cat "$HOME/.ssh/claude-gate.pub")' --block <subnet> --exempt '<ip> <ip>'"
}
main "$@"
