# MikroTik router

RouterOS configuration of the home router, kept in git as `/export` snapshots.
Nothing here is built by Nix; it is reference and runbook material.

| File | Content |
| --- | --- |
| `hAP-ax3.rsc` | Current configuration of the hAP ax³ (192.168.89.1), secrets omitted; the file name is the router identity |
| `archive/hap-lite-rb941-2nd.rsc` | Last configuration of the replaced hAP lite (192.168.88.1) |
| `migrations/2026-12-29-hap-lite-to-hap-ax3.rsc` | What was moved to the new router, and in which order |
| `../snippets/mikrotik-export.sh` | Pulls a fresh snapshot over SSH |

The hAP ax³ replaced the hAP lite on 2026-12-29; the old router is powered
off with its configuration intact.

## Snapshot

Needs key-based SSH (below). Then review and commit:

```
snippets/mikrotik-export.sh          # writes mikrotik/<identity>.rsc
git diff -- mikrotik/
```

The script normalises the output so that an unchanged router gives an empty
diff: CRLF to LF, no timestamp in the header, PPPoE account login redacted
(this repository is public). It refuses to write a file that contains a
password, passphrase or key. `- <out-file>` normalises an export read from
stdin instead, for a file saved elsewhere.

## Secrets

Two copies, with different jobs:

- `hAP-ax3.rsc` here is the plain `/export`. RouterOS leaves passwords,
  passphrases and keys out of it by design, so it documents the router but
  cannot restore it.
- The complete export belongs in the private backup, never in this
  repository (it is public). It lives in `~/.local/share/mikrotik-backup/`
  on the PC, a directory inside the home directory that rsnapshot covers,
  next to dated `/system backup save` copies of both routers. A binary backup
  is the only copy that also contains the user accounts.

  ```
  snippets/mikrotik-export.sh --sensitive admin@192.168.89.1 \
    ~/.local/share/mikrotik-backup/hAP-ax3.sensitive.rsc
  ```

  It runs `/export show-sensitive`, normalises the same way as the git copy,
  writes with mode 600 and refuses any path inside the repository.

Restore with `/import` for the export (same model and RouterOS version, create
the users first) or `/system backup load` for the binary backup. `.gitignore`
keeps `*.backup` and `*sensitive*` out of this repository.

## Changes

The router is the source of truth; this directory records it, like etckeeper.
RouterOS has no declarative "apply", and `/import` only adds (it never updates
or removes, and fails on duplicates), so a change is made on the router and
then committed from there:

1. For anything non-trivial, write the commands first, as in
   `migrations/`, and apply them in an SSH session with Safe Mode on.
2. `snippets/mikrotik-export.sh` and check that the diff is exactly what you
   intended: if you edited `hAP-ax3.rsc` beforehand, "no changes" after the
   pull means the router matches the repository.
3. Commit with the reason for the change.

## SSH access

- Key login for `admin` with the PC's `~/.ssh/id_ed25519`. Once a key is
  assigned, RouterOS refuses SSH password login; Winbox and WebFig still use
  the admin password, which belongs in a password manager.
- Host key type ed25519 (`/ip ssh set host-key-type=ed25519`), pinned on the
  PC in `programs.ssh.knownHosts`, reached through the `router` alias in
  `nixos-desktop/home-toly/ssh.nix`:

  ```nix
  "router" = {
    HostName = "192.168.89.1";
    User = "admin";
    IdentityFile = "~/.ssh/id_ed25519";
    IdentitiesOnly = "yes";
    PreferredAuthentications = "publickey";
  };
  ```

- Management services accept LAN addresses only
  (`/ip service set ssh address=192.168.89.0/24`, likewise winbox and www);
  telnet, ftp and the plain api are disabled. Nothing management-related is
  forwarded from WAN: remote access goes through a VPN, not through open ports.
- `ssh router '<command>'` runs one command without a terminal, which is what
  the snapshot script does. For anything risky use an interactive session with
  Safe Mode: `ssh router`, press Ctrl-X, and a dropped session reverts every
  change made in it.

Host key fingerprints:

| Router | Key | SHA256 |
| --- | --- | --- |
| hAP ax³ | ed25519 | `cWRdQHCpYfRz5XyDL9Ub+VZujwYEuC6bOp4S6x9METM` (set 2026-12-29, migration step A6) |
| hAP lite (archived) | ed25519 | `2WiB1iQbgGMdBokdf9OI2Gf8u65rX3m8RmoQrnJ5aR0` |

Public host key of the hAP ax³, for `programs.ssh.knownHosts."192.168.89.1".publicKey`:

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFi21kAbRav5miJzuAhHTgoKvcOd+CyI5N09j4GFbSPV
```

The key authorised for `admin` is the PC's `~/.ssh/id_ed25519.pub`
(`SHA256:KGjNNEuexr73G5oF3oH3fb8h1oBYx7aIOtlQkdFxL1Q=`). RouterOS 7.20 does
not include `/user ssh-keys` in an export, so it is recorded here instead.

## Addressing

| | |
| --- | --- |
| LAN | 192.168.89.0/24, router 192.168.89.1 |
| PC, wired, DHCP reservation | 192.168.89.2 |
| WAN | PPPoE on ether1, dynamic public IPv4, login and password in dotfiles-secrets |
| IPv6 | /64 delegated over DHCPv6-PD, assigned to the bridge: `2a00:4580:100:7e84::/64` (2026-12-29) |
| PC IPv6, static in `networking.nix` | `2a00:4580:100:7e84:6abc:9075:9ba4:83c7` |
| DDNS | `<serial>.sn.mynetname.net` through `/ip cloud`; `toly.is-cool.dev` is a CNAME to it |

Two modules depend on the LAN address and change together with it:
`nixos-desktop/amnezia/netns.nix` (LAN route, router as resolver) and
`nixos-desktop/router-syslog.nix` (accepts the router log from one address).

## Names on the LAN

LAN clients that use the router as their resolver get the PC's own LAN
addresses for `toly.is-cool.dev` and every subdomain: two `/ip dns static`
entries, one regular expression for A and one for AAAA. They connect to the
PC directly, so its logs show their real addresses. Everyone else gets the
public address and goes through the router ("hairpin"), in which case the PC
sees the router's address as the client. The router's own DDNS name is not
overridden and still leads to the router.

## Left behind on the hAP lite

Deliberately not migrated, see the archive for the exact entries:

- L2TP/IPsec, SSTP, OpenVPN and PPTP server settings and PPP secrets. The
  firewall rules that would expose them were disabled, so nothing used them.
  A VPN on the new router is a separate decision (WireGuard, or Back To Home).
- OSPF and BFD default entries and the IPsec profile tweak: leftovers of an
  upgrade from RouterOS 6.
- Neighbour table sizes and `udp-timeout=10s`: tuning for a device with
  32 MB of RAM, not needed with 1 GB.
- Bridge port costs and `port-cost-mode=short`: RouterOS 6 defaults carried
  over; the new router keeps the RouterOS 7 defaults.
- The disabled DNS overrides for `toly.is-cool.dev`: replaced by live
  split-horizon entries, see "Names on the LAN".
- `/ip cloud advanced use-local-address=yes`: with a public address on the
  PPPoE interface it publishes the same address as the default setting.
