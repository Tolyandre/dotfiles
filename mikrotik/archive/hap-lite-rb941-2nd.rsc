# by RouterOS 7.25.3
# Last export of the replaced router (192.168.88.1), taken 2026-12-29 before
# decommissioning. Reference only; passwords are not part of an export.
# software id = 3Q5M-IH47
#
# model = RB941-2nD
# serial number = 661606E8C73B
/interface list
add comment=defconf name=WAN
add comment=defconf name=LAN
/ip firewall connection tracking
set udp-timeout=10s
/ip neighbor discovery-settings
set discover-interface-list=LAN
/ip settings
set max-neighbor-entries=8192
/ipv6 settings
set max-neighbor-entries=8192
/interface wireless security-profiles
set [ find default=yes ] authentication-types=wpa-psk,wpa2-psk mode=\
    dynamic-keys supplicant-identity=MikroTik
/ip cloud
set ddns-enabled=yes
/ip cloud advanced
set use-local-address=yes
/ip dhcp-server network
add address=192.168.88.0/24 comment=defconf gateway=192.168.88.1
/ip dns static
add address=192.168.88.1 comment=defconf name=router.lan type=A
add address=192.168.88.2 comment=desktop name=desktop.lan type=A
add address=192.168.88.2 disabled=yes name=toly.is-cool.dev type=A
add address=192.168.88.2 disabled=yes name=immich.toly.is-cool.dev type=A
add address=2a00:4580:100:7e84:6abc:9075:9ba4:83c7 disabled=yes name=\
    toly.is-cool.dev type=AAAA
add address=2a00:4580:100:7e84:6abc:9075:9ba4:83c7 disabled=yes name=\
    immich.toly.is-cool.dev type=AAAA
/ip ipsec profile
set [ find default=yes ] dpd-interval=2m dpd-maximum-failures=5
/ip pool
add name=dhcp ranges=192.168.88.10-192.168.88.254
add name=VPN_pool ranges=192.168.2.2-192.168.2.250
add comment="Manjaro host" name=Manjaro ranges=192.168.88.2
/ip ssh
set known-hosts-validation=no
/ipv6 firewall address-list
add address=::/128 comment="defconf: unspecified address" list=bad_ipv6
add address=::1/128 comment="defconf: lo" list=bad_ipv6
add address=fec0::/10 comment="defconf: site-local" list=bad_ipv6
add address=::ffff:0.0.0.0/96 comment="defconf: ipv4-mapped" list=bad_ipv6
add address=::/96 comment="defconf: ipv4 compat" list=bad_ipv6
add address=100::/64 comment="defconf: discard only " list=bad_ipv6
add address=2001:db8::/32 comment="defconf: documentation" list=bad_ipv6
add address=2001:10::/28 comment="defconf: ORCHID" list=bad_ipv6
add address=3ffe::/16 comment="defconf: 6bone" list=bad_ipv6
add address=::224.0.0.0/100 comment="defconf: other" list=bad_ipv6
add address=::127.0.0.0/104 comment="defconf: other" list=bad_ipv6
add address=::/104 comment="defconf: other" list=bad_ipv6
add address=::255.0.0.0/104 comment="defconf: other" list=bad_ipv6
/system clock
set time-zone-name=Europe/Samara
/system ntp client servers
add address=time.cloudflare.com
add address=0.pool.ntp.org
add address=1.pool.ntp.org
/tool bandwidth-server
set enabled=no
/tool mac-server
set allowed-interface-list=LAN
/tool mac-server mac-winbox
set allowed-interface-list=LAN
/interface bridge
add admin-mac=6C:3B:6B:58:9E:C9 auto-mac=no comment=defconf name=bridge \
    port-cost-mode=short
/interface pppoe-client
add add-default-route=yes disabled=no interface=ether1 name=pppoe-Mark user=<redacted>
/interface wireless
set [ find default-name=wlan1 ] band=2ghz-b/g/n channel-width=20/40mhz-XX \
    country=russia disabled=no distance=indoors frequency=auto installation=\
    indoor mode=ap-bridge ssid=124 wireless-protocol=802.11
/interface list member
add comment=defconf interface=bridge list=LAN
add comment=defconf interface=ether1 list=WAN
add interface=pppoe-Mark list=WAN
/ip address
add address=192.168.88.1/24 comment=defconf interface=bridge network=\
    192.168.88.0
/ip dhcp-client
add comment=defconf disabled=yes interface=ether1 name=client1
/ip dhcp-server
add address-pool=dhcp interface=bridge lease-time=1d name=defconf
/ip dhcp-server lease
add address=192.168.88.11 client-id=1:30:a1:fa:5a:1f:81 mac-address=\
    30:A1:FA:5A:1F:81 server=defconf
add address=Manjaro client-id=1:c8:7f:54:67:63:d8 mac-address=\
    C8:7F:54:67:63:D8 server=defconf
/ip dns
set allow-remote-requests=yes servers=\
    1.1.1.1,1.0.0.1,2606:4700:4700::1111,2606:4700:4700::1001 \
    verify-doh-cert=yes
/ip firewall filter
add action=accept chain=input comment=\
    "defconf: accept established,related,untracked" connection-state=\
    established,related,untracked
add action=accept chain=input comment="Toly PPTP VPN" disabled=yes dst-port=\
    1723 log=yes protocol=tcp
add action=accept chain=input comment="Allow SSTP (toly)" connection-limit=\
    100,32 disabled=yes dst-port=443 protocol=tcp
add action=accept chain=input comment="Allow L2PT / IPSec VPN access" \
    disabled=yes dst-port=500,1701,4500 in-interface-list=WAN protocol=udp
add action=accept chain=input comment="Allow L2PT / IPSec VPN access" \
    disabled=yes in-interface-list=WAN protocol=ipsec-esp
add action=accept chain=input comment="Allow L2PT / IPSec VPN access" \
    disabled=yes in-interface-list=WAN protocol=ipsec-ah
add action=drop chain=input comment="defconf: drop invalid" connection-state=\
    invalid
add action=accept chain=input comment="defconf: accept ICMP" protocol=icmp
add action=accept chain=input comment=\
    "defconf: accept to local loopback (for CAPsMAN)" dst-address=127.0.0.1
add action=drop chain=input comment="defconf: drop all not coming from LAN" \
    in-interface-list=!LAN
add action=accept chain=forward comment="defconf: accept in ipsec policy" \
    ipsec-policy=in,ipsec
add action=accept chain=forward comment="defconf: accept out ipsec policy" \
    ipsec-policy=out,ipsec
add action=fasttrack-connection chain=forward comment="defconf: fasttrack" \
    connection-state=established,related
add action=accept chain=forward comment=\
    "defconf: accept established,related, untracked" connection-state=\
    established,related,untracked
add action=drop chain=forward comment="defconf: drop invalid" \
    connection-state=invalid
add action=drop chain=forward comment=\
    "defconf: drop all from WAN not DSTNATed" connection-nat-state=!dstnat \
    connection-state=new in-interface-list=WAN
/ip firewall nat
add action=masquerade chain=srcnat comment="defconf: masquerade" \
    ipsec-policy=out,none out-interface-list=WAN
add action=masquerade chain=srcnat comment="my hair pin" dst-address=\
    192.168.88.2 out-interface=bridge protocol=tcp
add action=dst-nat chain=dstnat comment="My_server https" dst-address-type=\
    local dst-port=443 protocol=tcp to-addresses=192.168.88.2
add action=dst-nat chain=dstnat comment="My_server http" dst-port=80 \
    in-interface-list=WAN protocol=tcp to-addresses=192.168.88.2
add action=dst-nat chain=dstnat comment="My_server ssh" dst-address-type=\
    local dst-port=12022 protocol=tcp to-addresses=192.168.88.2 to-ports=22
/ipv6 address
add from-pool=Mark_pool interface=bridge
/ipv6 dhcp-client
add dhcp-options="" interface=pppoe-Mark pool-name=Mark_pool \
    pool-prefix-length=64 request=prefix use-peer-dns=no
/ipv6 dhcp-server
add interface=bridge name=my_conf prefix-pool=Mark_pool
/ipv6 firewall filter
add action=accept chain=input comment=\
    "defconf: accept established,related,untracked" connection-state=\
    established,related,untracked
add action=drop chain=input comment="defconf: drop invalid" connection-state=\
    invalid
add action=accept chain=input comment="defconf: accept ICMPv6" protocol=\
    icmpv6
add action=accept chain=input comment="defconf: accept UDP traceroute" port=\
    33434-33534 protocol=udp
add action=accept chain=input comment=\
    "defconf: accept DHCPv6-Client prefix delegation." dst-port=546 protocol=\
    udp src-address=fe80::/10
add action=accept chain=input comment="defconf: accept IKE" disabled=yes \
    dst-port=500,4500 protocol=udp
add action=accept chain=input comment="defconf: accept ipsec AH" disabled=yes \
    protocol=ipsec-ah
add action=accept chain=input comment="defconf: accept ipsec ESP" disabled=\
    yes protocol=ipsec-esp
add action=accept chain=input comment=\
    "defconf: accept all that matches ipsec policy" disabled=yes \
    ipsec-policy=in,ipsec
add action=fasttrack-connection chain=forward comment="defconf: fasttrack" \
    connection-state=established,related
add action=accept chain=forward comment="MY accept tcp 80,443, 12022 WAN" \
    dst-port=80,443,12022 in-interface-list=WAN protocol=tcp
add action=drop chain=input comment=\
    "defconf: drop everything else not coming from LAN" in-interface-list=\
    !LAN
add action=accept chain=forward comment=\
    "defconf: accept established,related,untracked" connection-state=\
    established,related,untracked
add action=drop chain=forward comment="defconf: drop invalid" \
    connection-state=invalid
add action=drop chain=forward comment=\
    "defconf: drop packets with bad src ipv6" src-address-list=bad_ipv6
add action=drop chain=forward comment=\
    "defconf: drop packets with bad dst ipv6" dst-address-list=bad_ipv6
add action=drop chain=forward comment="defconf: rfc4890 drop hop-limit=1" \
    hop-limit=equal:1 protocol=icmpv6
add action=accept chain=forward comment="defconf: accept ICMPv6" protocol=\
    icmpv6
add action=accept chain=forward comment="defconf: accept HIP" protocol=139
add action=accept chain=forward comment="defconf: accept IKE" disabled=yes \
    dst-port=500,4500 protocol=udp
add action=accept chain=forward comment="defconf: accept ipsec AH" disabled=\
    yes protocol=ipsec-ah
add action=accept chain=forward comment="defconf: accept ipsec ESP" disabled=\
    yes protocol=ipsec-esp
add action=accept chain=forward comment=\
    "defconf: accept all that matches ipsec policy" disabled=yes \
    ipsec-policy=in,ipsec
add action=drop chain=forward comment=\
    "defconf: drop everything else not coming from LAN" in-interface-list=\
    !LAN
/ipv6 firewall nat
add action=masquerade chain=srcnat comment="my hair pin" out-interface=bridge \
    protocol=tcp
add action=dst-nat chain=dstnat comment="my_server http" dst-port=80 \
    in-interface-list=WAN protocol=tcp to-address=\
    2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128
add action=dst-nat chain=dstnat comment="my_server https" dst-address-type=\
    local dst-port=443 protocol=tcp to-address=\
    2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128
add action=dst-nat chain=dstnat comment="my_server ssh" dst-address-type=\
    local dst-port=12022 protocol=tcp to-address=\
    2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128 to-ports=22
/ipv6 nd
# automatic dns option advertising is not started, re-apply dns config
set [ find default=yes ] advertise-dns=yes hop-limit=64 other-configuration=\
    yes
/ppp profile
add local-address=192.168.2.1 name=vpn_profile remote-address=VPN_pool
/ppp secret
add disabled=yes name=toly_mikrotik_ppp service=pptp
add disabled=yes name=toly_openvpn profile=vpn_profile service=ovpn
add disabled=yes name=toly_sstp profile=vpn_profile service=sstp
add name=toly_vpn profile=vpn_profile
/routing bfd configuration
add disabled=no interfaces=all min-rx=200ms min-tx=200ms multiplier=5
/routing ospf instance
add disabled=no name=default-v2 version=2
add disabled=no name=default-v3 version=3
/system logging action
add name=desktop remote=192.168.88.2 src-address=192.168.88.1 target=remote
/system ntp client
set enabled=yes
/interface l2tp-server server
set allow-fast-path=yes authentication=mschap2 default-profile=vpn_profile \
    use-ipsec=required
/interface ovpn-server server
add auth=sha1 certificate="Toly MikroTik OpenVPN Server" cipher=aes256-cbc \
    mac-address=FE:46:27:D2:F4:E4 name=ovpn-server1
/interface sstp-server server
set authentication=mschap2 certificate="Toly MikroTik Server" \
    default-profile=vpn_profile pfs=yes
/ip service
set ftp disabled=yes
set telnet disabled=yes
set api disabled=yes
/routing ospf area
add area-id=0.0.0.0 disabled=yes instance=default-v2 name=backbone-v2 type=\
    default
add area-id=0.0.0.0 disabled=yes instance=default-v3 name=backbone-v3 type=\
    default
/system logging
add action=desktop topics=info
add action=desktop topics=error
add action=desktop topics=warning
add action=desktop topics=critical
/interface bridge port
add bridge=bridge comment=defconf ingress-filtering=no interface=ether2 \
    internal-path-cost=10 path-cost=10
add bridge=bridge comment=defconf ingress-filtering=no interface=ether3 \
    internal-path-cost=10 path-cost=10
add bridge=bridge comment=defconf ingress-filtering=no interface=ether4 \
    internal-path-cost=10 path-cost=10
add bridge=bridge comment=defconf ingress-filtering=no interface=wlan1 \
    internal-path-cost=10 path-cost=10
