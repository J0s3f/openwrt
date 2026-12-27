# load the vendor firmware into the chip (RAM only), test network on eth0.3; back to the image: bench/own_on.sh
wifi down radio1; sleep 1; killall inicd 2>/dev/null; rmmod rt2800eth 2>/dev/null; sleep 1
uci set wireless.radio1.disabled=1; uci set network.wtest.device=eth0.3
ip link add link eth0 name eth0.3 type vlan id 3 2>/dev/null; ip link set eth0.3 address 02:00:00:00:00:03; ip link set eth0.3 up
ubus call network reload; sleep 2
[ -e /sys/class/gpio/gpio513 ] || echo 513 > /sys/class/gpio/export; echo out > /sys/class/gpio/gpio513/direction
G=/sys/class/gpio/gpio513/value; [ -e $G ] || { echo "no GPIO"; exit 1; }
cd /tmp/fw; dd if=/dev/$(grep '"factory"' /proc/mtd | cut -d: -f1 | sed s/mtd/mtdblock/) of=eeprom bs=512 skip=64 count=1 2>/dev/null
INIC_SSID=N65U-OPEN-Test INIC_KEY= INIC_ENCRYPTION=none INIC_CHANNEL=1 INIC_HTMODE=HT40 INIC_COUNTRY=AT INIC_HIDDEN=0 INIC_ISOLATE=0 sh profile.sh | sed "s/^AccessPolicy0=.*/AccessPolicy0=1/; s/^AccessControlList0=.*/AccessControlList0=$(uci get wireless.wtest.maclist | tr " " ";")/" | sed "s/^VLAN_ID=.*/VLAN_ID=3/; s/^HT_BSSCoexistence=1/HT_BSSCoexistence=0/" > profile
(./inicd -b eth0.3 -r eth0.3 -f rt3352-inic.bin -p profile -e eeprom -g $G > inicd.log 2>&1 </dev/null &)
for i in $(seq 25); do sleep 1; ip -4 addr show eth0.3 | grep -q 192.168.77.1 && grep -qiE 'running|ready|up' inicd.log && break; done
cat inicd.log; ip -4 addr show eth0.3 | grep inet
pgrep tput >/dev/null || (./tput >/dev/null 2>&1 </dev/null &)
