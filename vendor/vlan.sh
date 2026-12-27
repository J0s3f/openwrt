# LAN on VLAN 5, chip alone in VLAN 1. Not saved; without /tmp/vlan-ok the router reboots after 100 s
kill $(ps w | grep '[u]ndo-run' | awk '{print $1}') 2>/dev/null; rm -f /tmp/vlan-ok
cat > /tmp/vlan-run.sh <<'X'
sw() { swconfig dev switch0 "$@"; }
(sleep 100; [ -e /tmp/vlan-ok ] || reboot) &
killall inicd; sleep 1
ip link add link eth0 name eth0.5 type vlan id 5; ip link set eth0.5 up
brctl delif br-lan eth0.1; brctl addif br-lan eth0.5
sw vlan 5 set ports "1 2 3 4 6t"; sw vlan 3 set ports "6t"; sw vlan 1 set ports "7 6t"
for p in 1 2 3 4; do sw port $p set pvid 5; done; sw port 7 set pvid 1
ip addr flush dev eth0.3; ip addr add 192.168.77.1/24 dev eth0.1; ip link set eth0.1 up
nft insert rule inet fw4 input iifname eth0.1 jump input_wtest
nft insert rule inet fw4 forward iifname eth0.1 drop; nft insert rule inet fw4 forward oifname eth0.1 drop
cd /tmp/fw; sed -i 's/^VLAN_ID=.*/VLAN_ID=1/' profile
./inicd -b eth0.1 -r eth0.1 -f rt3352-inic.bin -p profile -e eeprom -g /sys/class/gpio/gpio513/value > inicd.log 2>&1 &
X
(sh /tmp/vlan-run.sh >/tmp/vlan.log 2>&1 </dev/null &)
sleep 1
