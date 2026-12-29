#!/usr/bin/env bash
# Snapshot a MikroTik router's configuration as text, normalised so that an
# unchanged router gives an empty diff (see mikrotik/README.md).
#
# Usage:
#   snippets/mikrotik-export.sh [--sensitive] <ssh-alias|-> [out-file]
#     --sensitive  include passwords and keys as well (/export show-sensitive)
#     ssh-alias    ~/.ssh/config alias with key authentication (default:
#                  router); "-" reads an export saved elsewhere from stdin
#     out-file     default: mikrotik/<router identity>.rsc, or
#                  mikrotik/<ssh-alias>.rsc when the router has no identity
#
# Two copies, with different jobs:
#   default      plain /export, which RouterOS emits without secrets. This
#                copy is for git. The repository is public, so the PPPoE
#                account login is redacted, and a file that still contains a
#                password or key is refused.
#   --sensitive  the complete configuration. It can restore a router, the
#                plain export cannot. For the private backup only, never for
#                this repository: the script refuses to write it in here.
set -euo pipefail

sensitive=no
if [[ ${1:-} == --sensitive ]]; then
  sensitive=yes
  shift
  umask 077
fi
alias=${1:-router}
repo=$(cd "$(dirname "$0")/.." && pwd)
raw=$(mktemp)
tmp=$(mktemp)
trap 'rm -f "$raw" "$tmp"' EXIT
ssh_opts=(-o BatchMode=yes)
# WarnWeakCrypto exists since OpenSSH 10; older clients would reject it.
if ssh -G -o WarnWeakCrypto=no localhost > /dev/null 2>&1; then
  ssh_opts+=(-o WarnWeakCrypto=no)
fi

# CRLF to LF and no timestamp in the header.
normalize() {
  tr -d '\r' < "$raw" | sed -E '1s/^# [0-9-]+ [0-9:]+ by RouterOS/# by RouterOS/'
}

# The PPPoE login names the ISP account: keep it out of the public repo.
# It sits on the add line, which RouterOS may wrap right after "user=".
redact='
  /^\// { section = $0 }
  pending {
    rest = $0
    sub(/^ *("[^"]*"|[^ \\ ]*)/, "", rest)
    sub(/^ */, "", rest)
    print held (rest == "" ? "" : " " rest)
    pending = 0
    next
  }
  section ~ /^\/interface pppoe-client/ && / user=/ {
    if ($0 ~ / user=\\$/) {
      held = $0
      sub(/ user=.*$/, " user=<redacted>", held)
      pending = 1
      next
    }
    sub(/ user=("[^"]*"|[^ \\ ]*)/, " user=<redacted>")
  }
  { print }
'

if [[ $sensitive == yes ]]; then
  out=${2:?--sensitive needs an explicit out-file outside this repository}
  # realpath -m resolves the path without creating anything.
  case $(realpath -m -- "$out") in
    "$repo" | "$repo"/*)
      echo "refusing to write secrets inside $repo (it is public)" >&2
      exit 1
      ;;
  esac
fi

if [[ $alias == - ]]; then
  out=${2:?out-file is required when reading from stdin}
  cat > "$raw"
else
  # BatchMode: a missing key must fail, not fall back to a password prompt.
  # WarnWeakCrypto: RouterOS 7.20 offers no post-quantum key exchange, which
  # OpenSSH 10 would otherwise flag on every single connection.
  identity=$(
    ssh "${ssh_opts[@]}" -T "$alias" '/system identity print' |
      tr -d '\r' | sed -n 's/^ *name: *//p'
  )
  [[ $identity == MikroTik ]] && identity=   # factory default: not a name
  identity=$(printf '%s' "$identity" | tr -c 'A-Za-z0-9._\n-' '_')
  [[ $sensitive == no ]] && out=${2:-$repo/mikrotik/${identity:-$alias}.rsc}
  if [[ $sensitive == yes ]]; then
    ssh "${ssh_opts[@]}" -T "$alias" '/export show-sensitive' > "$raw"
  else
    ssh "${ssh_opts[@]}" -T "$alias" '/export' > "$raw"
  fi
fi
mkdir -p "$(dirname "$out")"

if [[ $sensitive == yes ]]; then
  normalize > "$tmp"
else
  normalize | awk "$redact" > "$tmp"
fi

grep -q '^# by RouterOS' "$tmp" || {
  echo "refusing to write $out: stdin is not a RouterOS export" >&2
  exit 1
}
# A plain export must not carry secrets; refuse rather than publish one.
if [[ $sensitive == no ]] && grep -nEq '(password|passphrase|pre-shared-key|private-key)=' "$tmp"; then
  echo "refusing to write $out: the export contains secrets" >&2
  exit 1
fi

# -f: comparing against a special file (a pipe, /dev/stdout) would block.
if [[ -f $out ]] && cmp -s "$tmp" "$out"; then
  echo "$out: no changes"
elif [[ $sensitive == yes ]]; then
  cat "$tmp" > "$out"
  chmod 600 "$out"
  echo "$out: updated"
else
  cat "$tmp" > "$out"
  echo "$out: updated, review with: git diff -- ${out#"$repo"/}"
fi
