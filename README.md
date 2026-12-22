# claudeproxymenubar

macOS menu bar switch that blocks or allows Claude Code at your squid proxies.
It only holds if Claude's machine has no other route out, and no login on the
proxies or anything that manages them.

## Setup (from the Mac)
1. `ssh-keygen -t ed25519 -f ~/.ssh/claude-gate -N ''`
2. On each proxy node (Alpine with OpenRC), as an admin user:
   - `sudo install -d /usr/local/sbin` (Alpine has none), then `sudo install -o root -g root -m 755 claude-gate /usr/local/sbin/`
   - `sudo adduser -D killswitch && echo 'killswitch:*' | sudo chpasswd -e`
   - `/home/killswitch/.ssh/authorized_keys`, owned by root, mode 644:
     `restrict,command="sudo -n /usr/local/sbin/claude-gate $SSH_ORIGINAL_COMMAND" <claude-gate.pub>`
   - `/etc/sudoers.d/claude-gate`, mode 440:
     `killswitch ALL=(root) NOPASSWD: /usr/local/sbin/claude-gate allow, /usr/local/sbin/claude-gate deny, /usr/local/sbin/claude-gate status`
   - `echo <subnet-to-block> | sudo tee /etc/squid/claude-gate.net`
   - `sudo touch /etc/squid/killed.acl` (before step 3)
3. Add `squid.conf.snippet` to squid.conf with your own exempt addresses; deploy one node at a time.
4. `mkdir -p ~/.config/claudeproxymenubar`, and put each node address on its own line in `nodes` there.
5. `ssh -F /dev/null -i ~/.ssh/claude-gate killswitch@<node> status` once per node, to record host keys.
6. Install the app:
   ```sh
   curl -fsSL https://raw.githubusercontent.com/baldwinsung/claudeproxymenubar/main/install.sh | sh -s -- <node1> <node2>
   ```
   It writes the node list (step 4) and makes the key (step 1) if missing. There is no
   auto-update. Claude may be able to push to your repos, so read `install.sh` first and
   set `VERSION=v1.N` to pin a release you have checked.

## Lock down
Remove every login Claude's machine has on the proxy nodes.

## Test
Block, then from Claude's machine `curl -x http://<proxy>:3128 -sI https://api.anthropic.com`
must be refused (403). Allow, and it must connect again.
