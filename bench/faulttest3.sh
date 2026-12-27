# on the router, same driver: faults while the driver starts
P=/sys/module/rt2800eth/parameters; D=/tmp/new; dmesg -c >/dev/null
wifi down; sleep 2; rmmod inicmeas 2>/dev/null; rmmod rt2800eth; sleep 1; before=$(ls /sys/class/ieee80211 | wc -l)
echo "== late greeting once, then the registration fails twice"
insmod $D/rt2800eth.ko f_hello=1 f_reg=2
for i in $(seq 40); do sleep 1; [ $(ls /sys/class/ieee80211 | wc -l) -gt $before ] && break; done; sleep 12
echo "radios before $before, now $(ls /sys/class/ieee80211 | wc -l) after $i s"
dmesg | grep -iE "TEST|rt2800eth|upload|warn|bug|RF chipset" | grep -v mode; dmesg -c >/dev/null
echo "== enabling fails once"; echo 1 > $P/f_on; (wifi up >/dev/null 2>&1 &); sleep 14
dmesg | grep -iE "TEST|rt2800eth|flush|warn|bug" | grep -v mode; echo "ssids $(iw dev | grep -c ssid)"
cat $P/dbg
