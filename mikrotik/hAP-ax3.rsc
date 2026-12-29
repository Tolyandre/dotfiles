# by RouterOS 7.20.8
# software id = J4UE-BJJ4
#
# model = C53UiG+5HPaxD2HPaxD
# serial number = HMD0B5N6SMR
/interface bridge
add admin-mac=D0:EA:11:85:45:20 auto-mac=no comment=defconf name=bridge
/interface wifi
set [ find default-name=wifi1 ] channel.skip-dfs-channels=10min-cac \
    configuration.country=Russia .mode=ap .ssid=124 disabled=no \
    security.authentication-types=wpa2-psk,wpa3-psk .ft=yes .ft-over-ds=yes
set [ find default-name=wifi2 ] channel.skip-dfs-channels=10min-cac \
    configuration.country=Russia .mode=ap .ssid=124 disabled=no \
    security.authentication-types=wpa2-psk,wpa3-psk .ft=yes .ft-over-ds=yes
/interface pppoe-client
add add-default-route=yes disabled=no interface=ether1 name=pppoe-Mark user=<redacted>
/interface list
add comment=defconf name=WAN
add comment=defconf name=LAN
/ip pool
add name=default-dhcp ranges=192.168.89.10-192.168.89.254
/ip dhcp-server
add address-pool=default-dhcp interface=bridge name=defconf
/system logging action
add name=desktop remote=192.168.89.2 src-address=192.168.89.1 target=remote
/disk settings
set auto-media-interface=bridge auto-media-sharing=yes auto-smb-sharing=yes
/interface bridge port
add bridge=bridge comment=defconf interface=ether2
add bridge=bridge comment=defconf interface=ether3
add bridge=bridge comment=defconf interface=ether4
add bridge=bridge comment=defconf interface=ether5
add bridge=bridge comment=defconf interface=wifi1
add bridge=bridge comment=defconf interface=wifi2
/ip neighbor discovery-settings
set discover-interface-list=LAN
/interface list member
add comment=defconf interface=bridge list=LAN
add comment=defconf interface=ether1 list=WAN
add interface=pppoe-Mark list=WAN
/ip address
add address=192.168.89.1/24 comment=defconf interface=bridge network=\
    192.168.89.0
/ip cloud
set ddns-enabled=yes
/ip dhcp-client
add comment=defconf disabled=yes interface=ether1
/ip dhcp-server lease
add address=192.168.89.2 client-id=1:c8:7f:54:67:63:d8 comment=\
    "nixos-desktop (eno1)" mac-address=C8:7F:54:67:63:D8 server=defconf
add address=192.168.89.11 client-id=1:30:a1:fa:5a:1f:81 comment=\
    "HONOR View20" mac-address=30:A1:FA:5A:1F:81 server=defconf
/ip dhcp-server network
add address=192.168.89.0/24 comment=defconf dns-server=192.168.89.1 gateway=\
    192.168.89.1
/ip dns
set allow-remote-requests=yes servers=\
    1.1.1.1,1.0.0.1,2606:4700:4700::1111,2606:4700:4700::1001
/ip dns static
add address=192.168.89.1 comment=defconf name=router.lan type=A
add address=192.168.89.2 comment=desktop name=desktop.lan type=A
add address=192.168.89.2 comment="PC: LAN clients connect directly" regexp=\
    "^(.*\\.)\?toly\\.is-cool\\.dev\$" type=A
add address=2a00:4580:100:7e84:6abc:9075:9ba4:83c7 comment=\
    "PC: LAN clients connect directly" regexp=\
    "^(.*\\.)\?toly\\.is-cool\\.dev\$" type=AAAA
/ip firewall filter
add action=accept chain=input comment=\
    "defconf: accept established,related,untracked" connection-state=\
    established,related,untracked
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
    connection-state=established,related hw-offload=yes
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
add action=dst-nat chain=dstnat comment="PC: https (+hairpin)" \
    dst-address-type=local dst-port=443 protocol=tcp to-addresses=\
    192.168.89.2
add action=dst-nat chain=dstnat comment="PC: http (WAN only)" dst-port=80 \
    in-interface-list=WAN protocol=tcp to-addresses=192.168.89.2
add action=dst-nat chain=dstnat comment="PC: ssh 12022 -> 22 (+hairpin)" \
    dst-address-type=local dst-port=12022 protocol=tcp to-addresses=\
    192.168.89.2 to-ports=22
add action=masquerade chain=srcnat comment=\
    "hairpin: LAN clients -> PC via router address" dst-address=192.168.89.2 \
    dst-port=443,22 out-interface=bridge protocol=tcp src-address=\
    192.168.89.0/24
/ip service
set ftp disabled=yes
set ssh address=192.168.89.0/24
set telnet disabled=yes
set www address=192.168.89.0/24
set winbox address=192.168.89.0/24
set api disabled=yes
/ip ssh
set host-key-type=ed25519
/ipv6 address
add from-pool=Mark_pool interface=bridge
/ipv6 dhcp-client
add interface=pppoe-Mark pool-name=Mark_pool request=prefix use-peer-dns=no
/ipv6 dhcp-server
add interface=bridge name=my_conf prefix-pool=Mark_pool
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
/ipv6 firewall filter
add action=accept chain=input comment=\
    "defconf: accept established,related,untracked" connection-state=\
    established,related,untracked
add action=drop chain=input comment="defconf: drop invalid" connection-state=\
    invalid
add action=accept chain=input comment="defconf: accept ICMPv6" protocol=\
    icmpv6
add action=accept chain=input comment="defconf: accept UDP traceroute" \
    dst-port=33434-33534 protocol=udp
add action=accept chain=input comment=\
    "defconf: accept DHCPv6-Client prefix delegation." dst-port=546 protocol=\
    udp src-address=fe80::/10
add action=accept chain=input comment="defconf: accept IKE" dst-port=500,4500 \
    protocol=udp
add action=accept chain=input comment="defconf: accept ipsec AH" protocol=\
    ipsec-ah
add action=accept chain=input comment="defconf: accept ipsec ESP" protocol=\
    ipsec-esp
add action=accept chain=input comment=\
    "defconf: accept all that matches ipsec policy" ipsec-policy=in,ipsec
add action=drop chain=input comment=\
    "defconf: drop everything else not coming from LAN" in-interface-list=\
    !LAN
add action=fasttrack-connection chain=forward comment="defconf: fasttrack6" \
    connection-state=established,related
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
add action=accept chain=forward comment="defconf: accept IKE" dst-port=\
    500,4500 protocol=udp
add action=accept chain=forward comment="defconf: accept ipsec AH" protocol=\
    ipsec-ah
add action=accept chain=forward comment="defconf: accept ipsec ESP" protocol=\
    ipsec-esp
add action=accept chain=forward comment=\
    "defconf: accept all that matches ipsec policy" ipsec-policy=in,ipsec
add action=accept chain=forward comment=\
    "PC: http, https, ssh (after dst-nat)" dst-address=\
    2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128 dst-port=80,443,22 \
    in-interface-list=WAN protocol=tcp
add action=drop chain=forward comment=\
    "defconf: drop everything else not coming from LAN" in-interface-list=\
    !LAN
/ipv6 firewall nat
add action=masquerade chain=srcnat comment=\
    "hairpin: LAN clients -> PC via router address" dst-address=\
    2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128 dst-port=443,22 out-interface=\
    bridge protocol=tcp src-address=2a00:4580:100:7e84::/64
add action=dst-nat chain=dstnat comment="PC: http (WAN only)" dst-port=80 \
    in-interface-list=WAN protocol=tcp to-address=\
    2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128
add action=dst-nat chain=dstnat comment="PC: https (+hairpin)" \
    dst-address-type=local dst-port=443 protocol=tcp to-address=\
    2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128
add action=dst-nat chain=dstnat comment="PC: ssh 12022 -> 22 (+hairpin)" \
    dst-address-type=local dst-port=12022 protocol=tcp to-address=\
    2a00:4580:100:7e84:6abc:9075:9ba4:83c7/128 to-ports=22
/ipv6 nd
set [ find default=yes ] hop-limit=64 other-configuration=yes
/system clock
set time-zone-name=Europe/Samara
/system identity
set name=hAP-ax3
/system logging
add action=desktop topics=info
add action=desktop topics=error
add action=desktop topics=warning
add action=desktop topics=critical
/system ntp client
set enabled=yes
/system ntp client servers
add address=time.cloudflare.com
add address=0.pool.ntp.org
add address=1.pool.ntp.org
/system routerboard mode-button
set enabled=yes on-event=dark-mode
/system routerboard wps-button
set enabled=yes on-event=wps-accept
/system script
add comment=defconf dont-require-permissions=no name=dark-mode owner=*sys \
    policy=ftp,reboot,read,write,policy,test,password,sniff,sensitive,romon \
    source="\r\
    \n   :if ([system leds settings get all-leds-off] = \"never\") do={\r\
    \n     /system leds settings set all-leds-off=immediate \r\
    \n   } else={\r\
    \n     /system leds settings set all-leds-off=never \r\
    \n   }\r\
    \n "
add comment=defconf dont-require-permissions=no name=wps-accept owner=*sys \
    policy=ftp,reboot,read,write,policy,test,password,sniff,sensitive,romon \
    source="\r\
    \n   :foreach iface in=[/interface/wifi find where (configuration.mode=\"a\
    p\" && disabled=no)] do={\r\
    \n     /interface/wifi wps-push-button \$iface;}\r\
    \n "
/tool bandwidth-server
set enabled=no
/tool mac-server
set allowed-interface-list=LAN
/tool mac-server mac-winbox
set allowed-interface-list=LAN
