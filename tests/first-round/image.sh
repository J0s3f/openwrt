I=192.168.77.109; T() { echo "== $1"; }
klog() { dmesg | grep -iE "TEST|rt2800eth wifi:|flush|crash|warn|bug|oops|large frames" | cut -c1-150; dmesg -c >/dev/null; }
p() { ping -c ${1:-10} -s 1400 -q $I | tail -2 | head -1; }
dmesg -c > /dev/null
T "forged register requests: random, random, real address"; sh /tmp/txtest.sh | grep answers
T "forged packets from the VLAN"; for t in "hello 31" "hello 0" "frag 31 1" "stat_long 31" "stat_long 31 1" "stat_alien 31 1" "stat_starts 31 1"; do (/tmp/fw/udpq $I 4 1400 2000 >/dev/null &); sh /tmp/rxtest.sh $t | head -1; done; dmesg -c >/dev/null; p
T "VLAN offload off"; insmod /tmp/vlanoff.ko on=0 2>/dev/null; sleep 1; p; T "and on again"; insmod /tmp/vlanoff.ko on=1 2>/dev/null; sleep 1; p; klog
T "wifi restart 6 times under load, 4 categories"; (/tmp/fw/udpq $I 55 1400 4000 >/dev/null 2>&1 &); for i in 1 2 3 4 5 6; do sleep 3; wifi down radio1; sleep 1; wifi up radio1; sleep 4; done; sleep 4; klog; iw dev | grep -c ssid
