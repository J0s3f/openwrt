# runs on the router: open test network 192.168.77.0/24, only for one client, not committed
uci -q batch <<'U'
set wireless.wtest=wifi-iface
set wireless.wtest.device=radio1
set wireless.wtest.mode=ap
set wireless.wtest.network=wtest
set wireless.wtest.ssid=N65U-OPEN-Test
set wireless.wtest.encryption=none
set wireless.wtest.macfilter=allow
set wireless.wtest.maclist=02:00:00:00:00:11
set network.wtest=interface
set network.wtest.proto=static
set network.wtest.ipaddr=192.168.77.1
set network.wtest.netmask=255.255.255.0
set dhcp.wtest=dhcp
set dhcp.wtest.interface=wtest
set dhcp.wtest.start=100
set dhcp.wtest.limit=20
set dhcp.wtest.leasetime=1h
set dhcp.wtest.dhcpv4=server
delete dhcp.wtest.dhcp_option
add_list dhcp.wtest.dhcp_option=3
add_list dhcp.wtest.dhcp_option=6
set firewall.wtest=zone
set firewall.wtest.name=wtest
set firewall.wtest.network=wtest
set firewall.wtest.input=REJECT
set firewall.wtest.output=ACCEPT
set firewall.wtest.forward=REJECT
set firewall.wtest1=rule
set firewall.wtest1.src=wtest
set firewall.wtest1.proto=udp
set firewall.wtest1.dest_port=67
set firewall.wtest1.target=ACCEPT
set firewall.wtest2=rule
set firewall.wtest2.src=wtest
set firewall.wtest2.proto=tcp udp
set firewall.wtest2.dest_port=5001-5010
set firewall.wtest2.target=ACCEPT
U
/etc/init.d/network reload; (wifi reload >/dev/null 2>&1 &); sleep 12; /etc/init.d/dnsmasq restart 2>/dev/null; /etc/init.d/firewall reload 2>/dev/null; sleep 2
pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)
iw dev | grep ssid; ip -4 addr | grep 77; uci changes | wc -l; dmesg | grep -iE "large frames|does not pass" | tail -2
