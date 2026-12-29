# Migration: hAP lite (RB941-2nD, RouterOS 7.25.3, 192.168.88.1) -> hAP ax3
# (C53UiG+5HPaxD2HPaxD, RouterOS 7.20.8, 192.168.89.1)
#
# Record of what is moved to the NEW router, and in which order. The old
# router is never changed, so rolling back is putting the cables back.
# Review mikrotik/README.md first. Paste one commented block at a time, in an
# SSH session with Safe Mode on (ssh router, then Ctrl-X): a dropped session
# then reverts everything done in it.
#
# No secrets here. The PPPoE password is already stored in the existing,
# disabled, pppoe-Mark entry; the WiFi passphrase is pasted by hand in B5.
#
# Phase A - preparation. Safe now, while the new router is not the gateway:
#           nothing below changes how packets flow.
# Phase B - cutover (see B0 for the cable moves).

# ---------------------------------------------------------------------------
# Phase A: preparation
# Applied 2026-12-29 over SSH, one deviation from the first draft (see A5).
# The result is mikrotik/hAP-ax3.rsc. A restore point from before Phase A is
# on the router as before-phase-a.backup.
# ---------------------------------------------------------------------------

# A1. Name the router. Shows in the console prompt and as the tag of the log
#     lines the PC receives. The DDNS name comes from the serial number and
#     does not change.
/system identity set name=hAP-ax3

# A2. Time synchronisation. The NTP client is disabled on the new router, so
#     only MikroTik Cloud sets the clock: once at startup, and only for as
#     long as NTP stays disabled. DDNS, log timestamps and certificates need
#     a correct clock. Same servers as on the old router.
/system ntp client set enabled=yes
/system ntp client servers add address=time.cloudflare.com
/system ntp client servers add address=0.pool.ntp.org
/system ntp client servers add address=1.pool.ntp.org

# A3. Upstream DNS. The PPPoE client ignores the ISP's DNS servers
#     (use-peer-dns=no, as on the old router) and the temporary DHCP uplink
#     goes away in B1, so without static servers the router, and with it the
#     whole LAN, would have no resolver at all.
/ip dns set allow-remote-requests=yes servers=1.1.1.1,1.0.0.1,2606:4700:4700::1111,2606:4700:4700::1001
/ip dns static add address=192.168.89.2 comment=desktop name=desktop.lan type=A

# A4. Fixed addresses for the PC (wired NIC) and the phone, with the same
#     client-ids as the old reservations. NAT targets, desktop.lan and the
#     syslog target all rely on the PC being 192.168.89.2.
/ip dhcp-server lease add address=192.168.89.2 client-id=1:c8:7f:54:67:63:d8 mac-address=C8:7F:54:67:63:D8 server=defconf comment="nixos-desktop (eno1)"
/ip dhcp-server lease add address=192.168.89.11 client-id=1:30:a1:fa:5a:1f:81 mac-address=30:A1:FA:5A:1F:81 server=defconf comment="HONOR View20"

# A5. Send the router log to the PC (rsyslogd, see router-syslog.nix on the
#     router-syslog branch). The PC accepts it from one address only: change
#     192.168.88.1 to 192.168.89.1 there too. It listens on eno1 only, so the
#     PC has to be wired to the new router for this to work.
#     Action names may contain letters and digits only: "to-desktop" was
#     rejected, hence "desktop", as on the old router. The PC side does not
#     look at the name.
/system logging action add name=desktop remote=192.168.89.2 remote-port=514 src-address=192.168.89.1 target=remote
/system logging add action=desktop topics=info
/system logging add action=desktop topics=error
/system logging add action=desktop topics=warning
/system logging add action=desktop topics=critical

# A6. SSH: modern host key, then key login from the PC.
#     Setting the type regenerates the host key immediately. Do it before the
#     key is pinned anywhere, then record the new fingerprint in README.md:
#       ssh-keyscan -t ed25519 192.168.89.1
#     Once a key is assigned to admin, RouterOS refuses SSH password login.
#     Winbox and WebFig keep using the admin password.
/ip ssh set host-key-type=ed25519
# New host key: SHA256:cWRdQHCpYfRz5XyDL9Ub+VZujwYEuC6bOp4S6x9METM (ed25519).
# This one-liner works on 7.20.8:
/user ssh-keys add user=admin key="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBVGx7UWq5lb4fLq1vS8U4BQhibJvkRWsFQhSzjjYadu Manjaro"
# Alternative, on any version: upload ~/.ssh/id_ed25519.pub to the router's
# file list and run
#   /user ssh-keys import public-key-file=id_ed25519.pub user=admin

# A7. Management services. Telnet, ftp, the plain api and the bandwidth-test
#     server are switched off, as on the old router. What stays on accepts
#     LAN addresses only: the firewall already drops WAN input, this keeps
#     holding if a firewall rule is ever relaxed (a VPN interface, say).
/ip service set telnet disabled=yes
/ip service set ftp disabled=yes
/ip service set api disabled=yes
/ip service set ssh address=192.168.89.0/24
/ip service set winbox address=192.168.89.0/24
/ip service set www address=192.168.89.0/24
/tool bandwidth-server set enabled=no

# A8. IPv6, copied from the old router. Inert until the PPPoE link carries
#     IPv6 (phase B): the dhcp-client shows as invalid until then.
#     The ISP delegates a /64 over DHCPv6-PD and no address. It goes on the
#     bridge and is announced by RA (SLAAC: phones, Linux, macOS). The O flag
#     tells clients to ask DHCPv6 for other options. Windows needs the M flag
#     (managed-address-configuration=yes) to get an address; the old router
#     did not set it either.
/ipv6 dhcp-client add dhcp-options="" interface=pppoe-Mark pool-name=Mark_pool pool-prefix-length=64 request=prefix use-peer-dns=no
/ipv6 address add from-pool=Mark_pool interface=bridge
/ipv6 dhcp-server add interface=bridge name=my_conf prefix-pool=Mark_pool
/ipv6 nd set [find default=yes] advertise-dns=yes hop-limit=64 other-configuration=yes

# ---------------------------------------------------------------------------
# Phase B: cutover, completed 2026-12-29
# B0.1, B2, B3 and B5 were done over SSH. The cable moves, B1 and B4 were done
# by hand in WebFig (the old router had to be powered off for the swap, so
# there was no step-by-step window). The ISP delegated the same IPv4 address
# and the same IPv6 prefix as before. Backups of both routers are on the PC
# under ~/.local/share/mikrotik-backup/.
# ---------------------------------------------------------------------------

# B0. Before touching anything:
#     1. Old router: full backup, download both files to the PC and put them
#        in the private backup (see README.md). They contain every password
#        in clear text.
#          /system backup save name=hap-lite-final
#          /export show-sensitive file=hap-lite-final-sensitive
#     2. Cables:
#        - ISP uplink: from the old router's ether1 to the new router's ether1
#        - the cable between the old router's LAN and the new router's ether1
#          is removed
#        - the PC's cable goes to a LAN port (ether2..ether5) of the new
#          router; the PC then has 192.168.89.2 and everything below runs over
#          the wire, not WiFi.
#     3. Safe Mode on (Ctrl-X).
#     Rollback: cables back, old router on. Its configuration is untouched.

# B1. The temporary DHCP uplink (ether1 behind the old LAN) is gone. Without
#     this the router could still accept an address and a default route from
#     the ISP's access network.
/ip dhcp-client disable [find interface=ether1]

# B2. IPv4 port forwards to the PC, as on the old router.
#     443 and 12022 match any address of the router (dst-address-type=local):
#     the dynamic PPPoE address and the LAN address. LAN clients reaching the
#     sites by public name take this "hairpin" path too.
#     Port 80 stays WAN-only, so http://192.168.89.1 keeps opening WebFig.
/ip firewall nat
add action=dst-nat chain=dstnat comment="PC: https (+hairpin)" dst-address-type=local dst-port=443 protocol=tcp to-addresses=192.168.89.2
add action=dst-nat chain=dstnat comment="PC: http (WAN only)" dst-port=80 in-interface-list=WAN protocol=tcp to-addresses=192.168.89.2
add action=dst-nat chain=dstnat comment="PC: ssh 12022 -> 22 (+hairpin)" dst-address-type=local dst-port=12022 protocol=tcp to-addresses=192.168.89.2 to-ports=22
# Hairpin: the PC's replies have to go back through the router, so LAN
# clients are hidden behind the router address. The old rule had neither
# src-address nor dst-port and masqueraded every client, external ones too:
# the PC saw all of them as 192.168.88.1. Limited here to LAN sources and the
# forwarded ports (12022 is already translated to 22 at this point).
add action=masquerade chain=srcnat comment="hairpin: LAN clients -> PC via router address" dst-address=192.168.89.2 dst-port=443,22 out-interface=bridge protocol=tcp src-address=192.168.89.0/24

# B3. IPv6: same shape. The DDNS name gets an AAAA record with the router's
#     address (2a00:4580:100:7e84::), so clients arrive at the router and are
#     forwarded to the PC's static address.
#     If the ISP ever delegates a different prefix, the PC address in
#     networking.nix and these rules have to follow.
# B2 and B3 were applied on 2026-12-29 before any cable moved: they are inert
# until the WAN exists. Rules show as invalid (I) until the PC is on the LAN
# with its addresses. RouterOS 7.20 names the IPv6 target "to-address"
# (singular); the old router's 7.25 export writes "to-addresses".
/ipv6 firewall nat
add action=dst-nat chain=dstnat comment="PC: http (WAN only)" dst-port=80 in-interface-list=WAN protocol=tcp to-address=2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128
add action=dst-nat chain=dstnat comment="PC: https (+hairpin)" dst-address-type=local dst-port=443 protocol=tcp to-address=2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128
add action=dst-nat chain=dstnat comment="PC: ssh 12022 -> 22 (+hairpin)" dst-address-type=local dst-port=12022 protocol=tcp to-address=2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128 to-ports=22
add action=masquerade chain=srcnat comment="hairpin: LAN clients -> PC via router address" dst-address=2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128 dst-port=443,22 out-interface=bridge protocol=tcp src-address=2a00:4580:100:7e84::/64
# The forward chain sees the translated port, so this is 22, not 12022. The
# old rule listed 12022 and therefore never matched the SSH forward.
/ipv6 firewall filter
add action=accept chain=forward comment="PC: http, https, ssh (after dst-nat)" dst-address=2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128 dst-port=80,443,22 protocol=tcp in-interface-list=WAN place-before=[find chain=forward comment="defconf: drop everything else not coming from LAN"]

# B4. Bring the WAN up. The entry exists with its credentials, so this only
#     makes the connection.
/interface pppoe-client enable pppoe-Mark
#     If the ISP refuses for a minute or two, it still holds the old session;
#     wait and retry. Checks on the router:
#       /interface pppoe-client monitor pppoe-Mark once    status: connected
#       /ip cloud print                                   public-address
#       /ipv6 dhcp-client print                           bound, prefix
#       /ipv6 route print                                 ::/0 via pppoe-Mark
#     From the PC:
#       dig +short toly.is-cool.dev A AAAA @1.1.1.1       new address, AAAA
#       ping -6 -c3 2606:4700:4700::1111
#       run-with-vpn curl -sI https://toly.is-cool.dev    seen from outside

# B5. WiFi: same SSID and passphrase as the old router, now on both bands.
#     Last step, and while the PC is wired to the router: its WiFi drops when
#     the SSID changes. Then power the old router off, so "124" exists once.
#     WPA2+WPA3 replaces the old WPA+WPA2; use wpa2-psk alone if an old device
#     cannot join. Enter the passphrase in Winbox (WiFi -> SSID) if it
#     contains quotes or spaces. Pick the country from the list there if the
#     router rejects the name.
/interface wifi set [find default-name=wifi1] .ssid=124 configuration.country="Russia" security.authentication-types=wpa2-psk,wpa3-psk security.passphrase="<passphrase of SSID 124>"
/interface wifi set [find default-name=wifi2] .ssid=124 configuration.country="Russia" security.authentication-types=wpa2-psk,wpa3-psk security.passphrase="<passphrase of SSID 124>"

# B6. PC side. Done 2026-12-29 in the working tree, not switched yet:
#     - nixos-desktop/amnezia/netns.nix: LAN route and resolver on
#       192.168.89.x
#     - nixos-desktop/caddy/caddy.nix: 661606e8c73b.sn.mynetname.net, the old
#       router's DDNS name, dropped
#     - nixos-desktop/home-toly/ssh.nix: "router" alias, key-only;
#       configuration.nix: router host key pinned in programs.ssh.knownHosts
#     Still open: nixos-desktop/router-syslog.nix (branch router-syslog) has
#     to accept the log from 192.168.89.1 instead of 192.168.88.1. Until then
#     rsyslogd drops everything the new router sends.
#     Snapshot after the rebuild:
#       snippets/mikrotik-export.sh router
#     (before it: snippets/mikrotik-export.sh admin@192.168.89.1)

# B7. Split-horizon DNS (2026-12-29), so that LAN clients connect to the PC
#     directly and the PC sees their real addresses: over hairpin NAT every
#     LAN client shows up as 192.168.89.1. One regular expression covers
#     toly.is-cool.dev and every subdomain, as A and as AAAA; without the
#     AAAA entry IPv6-preferring clients would still take the hairpin path.
#     match-subdomain does not exist on 7.20. The router's own DDNS name is
#     deliberately left alone. Clients with their own DNS settings (Private
#     DNS, DoH) still go through hairpin, which keeps working.
/ip dns static add regexp="^(.*\\.)?toly\\.is-cool\\.dev\$" address=192.168.89.2 comment="PC: LAN clients connect directly"
/ip dns static add regexp="^(.*\\.)?toly\\.is-cool\\.dev\$" type=AAAA address=2a00:4580:100:7e84:6abc:9075:9ba4:83c7 comment="PC: LAN clients connect directly"
