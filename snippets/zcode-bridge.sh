#!/usr/bin/env bash
# Agent sudo bridge: the user starts this once per session with sudo; it then
# executes agent-supplied commands as root until stopped, so the sudo password
# is typed exactly once. Built for ZCode sessions on this host.
#
# Usage (in a terminal that stays open):
#   sudo bash /dotfiles-repo/snippets/zcode-bridge.sh [runtime-dir]
# Detached variant (survives terminal close; watch/stop via systemd):
#   sudo systemd-run --unit=zcode-bridge \
#     bash /dotfiles-repo/snippets/zcode-bridge.sh [runtime-dir]
#   journalctl -u zcode-bridge -f        # watch output
#   sudo systemctl stop zcode-bridge     # stop
#
# Agent side (as the calling user, no root needed):
#   send a command:  printf '%s\n' '<command>' > "$fifo"
#   read results:    tail "$runtime/out.log"  - every command ends with a
#                    "=== EXIT n ===" marker line
#   shut down:       send the marker line __EXIT__ (or Ctrl-C in terminal)
#
# The FIFO is held open RDWR on fd 3 for the whole session. Without that,
# read() sees "no writers on the FIFO" and returns EOF right after the first
# command completes, silently killing the bridge (2026-11-29 bug). Per-
# command writer open/close cycles are safe while fd 3 is held.
#
# Runtime dir defaults to $XDG_RUNTIME_DIR/zcode-bridge (session tmpfs, 700)
# and can be overridden as the first argument. When started via sudo it is
# chowned to the invoking user so the agent can write the FIFO; the root
# script itself bypasses those permissions anyway. A session lock prevents
# accidentally running two bridges on the same FIFO.

# Default runtime dir: must be reachable by the agent-side user (they write
# the FIFO and read the log). Non-root runs use XDG_RUNTIME_DIR. Root runs
# resolve the agent user - SUDO_USER under sudo; a systemd-run unit has
# neither SUDO_USER nor XDG_RUNTIME_DIR, so fall back to the owner of the one
# non-root /run/user/<uid> on this single-user host (or pass the dir
# explicitly as the first argument).
if [ -n "${1:-}" ]; then
  runtime="$1"
elif [ "$(id -u)" = 0 ]; then
  u="${SUDO_USER:-}"
  if [ -z "$u" ]; then
    for d in /run/user/*; do
      [ -d "$d" ] || continue
      o=$(stat -c %U "$d" 2>/dev/null) || continue
      [ "$o" != root ] && u="$o" && break
    done
  fi
  [ -n "$u" ] || u=root
  runtime="/run/user/$(id -u "$u")/zcode-bridge"
else
  runtime="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/zcode-bridge"
fi
mkdir -p "$runtime"
chmod 700 "$runtime" 2>/dev/null || true
# Agent-side processes run as the invoking user and must reach the FIFO and
# log. SUDO_USER covers the sudo case; a systemd-run unit has no SUDO_USER,
# so fall back to the owner of the runtime dir's parent (e.g. /run/user/1000
# is toly-owned, 700 - only toly can be intended).
if [ "$(id -u)" = 0 ]; then
  owner="${SUDO_USER:-$(stat -c %U "$(dirname "$runtime")" 2>/dev/null || echo root)}"
  chown -R "$owner" "$runtime"
fi

# PID-file lock with takeover: a bridge killed by a terminal close leaves a
# stale lock behind, and the next start must not refuse forever.
lock="$runtime/session.lock"
if [ -s "$lock" ] && kill -0 "$(cat "$lock" 2>/dev/null)" 2>/dev/null; then
  echo "bridge already running (pid $(cat "$lock")) in $runtime" >&2
  exit 1
fi
echo $$ > "$lock"
trap 'rm -f "$lock"' EXIT

fifo="$runtime/cmd.fifo"
[ -p "$fifo" ] || mkfifo --mode=600 "$fifo"
# The FIFO is created after the chown above, so without this it stays
# root:root 0600 and the agent's `printf ... > cmd.fifo` fails with
# "Permission denied" (2026-12-27 bug). owner is only set for root runs.
[ -z "${owner:-}" ] || chown "$owner" "$fifo"
: > "$runtime/out.log"

echo "bridge ready (root)"
echo "  send commands : printf '%s\n' '<command>' > $fifo"
echo "  read results  : $runtime/out.log"
echo "  stop          : send __EXIT__ or Ctrl-C"

exec 3<> "$fifo"
while IFS= read -r -u 3 cmd; do
  [ -z "$cmd" ] && continue
  if [ "$cmd" = "__EXIT__" ]; then
    echo "bridge closed"
    break
  fi
  echo "\$ $cmd"
  eval "$cmd" 2>&1 | tee -a "$runtime/out.log"
  printf '=== EXIT %s ===\n' "${PIPESTATUS[0]}" | tee -a "$runtime/out.log"
done
