#!/bin/sh
# Set up the gate on one squid node (Alpine with OpenRC), as root. Safe to re-run.
#   wget -qO- https://raw.githubusercontent.com/baldwinsung/claudeproxymenubar/main/proxy-install.sh |
#     sudo sh -s -- --key '<claude-gate.pub>' --block <subnet> [--exempt '<ip> <ip>']
# Set REF to a tag you have checked (sudo REF=v1.N sh ...) to fetch claude-gate from it.
set -eu

die() { echo "proxy-install: $*" >&2; exit 1; }

main() {
    repo=baldwinsung/claudeproxymenubar
    key='' block='' exempt=''
    while [ $# -gt 0 ]; do
        [ $# -ge 2 ] || die "$1 needs a value"
        case "$1" in
            --key) key=$2 ;;
            --block) block=$2 ;;
            --exempt) exempt=$2 ;;
            *) die "unknown option $1" ;;
        esac
        shift 2
    done

    case "$key" in "ssh-ed25519 "*) ;; *) die "--key must be the ssh-ed25519 public key from the Mac" ;; esac
    [ "$(printf '%s\n' "$key" | wc -l)" -eq 1 ] || die "--key must be one line"
    case "$block" in ''|*[!0-9a-fA-F.:/]*) die "--block must be one address or subnet" ;; esac
    case "$exempt" in *[!0-9a-fA-F.:/\ ]*) die "--exempt takes addresses separated by spaces" ;; esac
    [ "$(id -u)" -eq 0 ] || die "run as root"
    for c in squid rc-service sudo wget; do
        command -v "$c" >/dev/null || die "$c is not installed"
    done

    conf=/etc/squid/squid.conf
    [ -f "$conf" ] || die "no $conf"
    work=$(mktemp -d)
    trap 'rm -rf "$work"' EXIT

    wget -qO "$work/claude-gate" "https://raw.githubusercontent.com/$repo/${REF:-main}/claude-gate"
    head -n 1 "$work/claude-gate" | grep -q '^#!/bin/sh' || die "claude-gate download failed"
    install -d /usr/local/sbin /etc/sudoers.d
    install -o root -g root -m 755 "$work/claude-gate" /usr/local/sbin/claude-gate

    id killswitch >/dev/null 2>&1 || adduser -D killswitch
    echo 'killswitch:*' | chpasswd -e
    install -d -o root -g root -m 755 /home/killswitch/.ssh
    printf 'restrict,command="sudo -n /usr/local/sbin/claude-gate $SSH_ORIGINAL_COMMAND" %s\n' "$key" > "$work/authorized_keys"
    install -o root -g root -m 644 "$work/authorized_keys" /home/killswitch/.ssh/authorized_keys

    g=/usr/local/sbin/claude-gate
    echo "killswitch ALL=(root) NOPASSWD: $g allow, $g deny, $g status" > "$work/sudoers"
    install -o root -g root -m 440 "$work/sudoers" /etc/sudoers.d/claude-gate

    echo "$block" > /etc/squid/claude-gate.net
    touch /etc/squid/killed.acl   # keeps the current block on a re-run

    # Our marked block goes above the first http_access line.
    sed '/^# claude-gate begin$/,/^# claude-gate end$/d' "$conf" > "$work/base"
    if grep -q '^http_access deny killed ' "$work/base"; then
        echo "squid.conf already has its own 'killed' rule; left as it is."
    else
        grep -q '^http_access ' "$work/base" || die "no http_access line in $conf"
        {
            echo '# claude-gate begin'
            echo 'acl killed src "/etc/squid/killed.acl"'
            if [ -n "$exempt" ]; then
                echo "acl gate_exempt src $exempt"
                echo 'http_access deny killed !gate_exempt'
            else
                echo 'http_access deny killed all'
            fi
            echo '# restart drops open tunnels after 1s instead of the default 30s'
            echo 'shutdown_lifetime 1 seconds'
            echo '# claude-gate end'
        } > "$work/block"
        awk -v f="$work/block" '/^http_access / && !done { while ((getline l < f) > 0) print l; done = 1 } { print }' \
            "$work/base" > "$work/new"
        cp -p "$conf" "$conf.before-claude-gate"
        cat "$work/new" > "$conf"
        if ! squid -k parse >/dev/null 2>&1; then
            cat "$conf.before-claude-gate" > "$conf"
            die "squid rejected the new config; restored the old one"
        fi
        rc-service squid restart
    fi
    echo "Gate status: $(/usr/local/sbin/claude-gate status)"
}
main "$@"
