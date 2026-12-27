# runs on the router: ports and VLANs back to the normal state, after vlan.sh
kill $(ps w | grep '[v]lan-run' | awk '{print $1}') 2>/dev/null; rm -f /tmp/vlan-ok; cat > /tmp/undo-run.sh <<'X'
sw() { swconfig dev switch0 "$@"; }
(sleep 100; [ -e /tmp/vlan-ok ] || reboot) &
killall inicd; sleep 1; echo 513 > /sys/class/gpio/unexport
ip addr flush dev eth0.1; ip link del eth0.3
sw vlan 1 set ports "1 2 3 4 6t"; sw vlan 5 set ports ""; sw vlan 3 set ports "7 6t"
for p in 1 2 3 4; do sw port $p set pvid 1; done; sw port 7 set pvid 3
brctl delif br-lan eth0.5; brctl addif br-lan eth0.1; ip link del eth0.5
uci revert network; uci revert wireless
uci set wireless.wtest.ssid=N65U-OPEN-Test; uci set wireless.wtest.encryption=none
/etc/init.d/firewall restart; ubus call network reload; sleep 1; modprobe rt2800eth
X
(sh /tmp/undo-run.sh >/tmp/vlan.log 2>&1 </dev/null &)
sleep 1
