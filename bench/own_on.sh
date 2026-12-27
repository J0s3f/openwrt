# back to our firmware; $OPEN=1: test network open instead of OWE (not saved)
killall inicd 2>/dev/null; sleep 1;  [ -e /sys/class/gpio/gpio513 ] && echo 513 > /sys/class/gpio/unexport
uci revert network; uci revert wireless; [ "$OPEN" = 1 ] && { uci set wireless.wtest.ssid=N65U-OPEN-Test; uci set wireless.wtest.encryption=none; }
ip link del eth0.3 2>/dev/null; ubus call network reload; sleep 1
lsmod | grep -q '^rt2800eth' || modprobe rt2800eth
for i in $(seq 30); do sleep 1; iw dev | grep -q "$([ "$OPEN" = 1 ] && echo OPEN || echo OWE)" && break; [ $i = 12 ] && (wifi up &) ; done
iw dev | grep ssid; ip -4 addr | grep 192.168.77; pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)
