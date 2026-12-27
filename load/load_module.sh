# load_module.sh KO [PARAMS]: load another rt2800eth.ko with the firmware in /tmp/r3
cd "$(dirname "$0")/.."; . bench/fw.sh; K=$1; shift; timeout 20 ssh -T $SSHO root@192.168.1.1 'cat > /tmp/r3/rt2800eth.ko' < $K
{ echo "PAR='$*'"; cat <<'X'
rmmod fwstat 2>/dev/null; wifi down; sleep 2; rmmod rt2800eth; dmesg -c >/dev/null; insmod /tmp/r3/rt2800eth.ko $PAR; for i in $(seq 30); do sleep 1; dmesg | grep -q "RF chipset 000c" && break; done; (wifi up >/dev/null 2>&1 &); for i in $(seq 40); do sleep 1; iw dev | grep -q OPEN && ip -4 addr | grep -q 77.1/ && break; done; /etc/init.d/dnsmasq restart 2>/dev/null; /etc/init.d/firewall reload 2>/dev/null; dmesg | grep -iE "firmware is running|cannot|version|unknown"
X
} | timeout 110 bash router.sh
con && echo "laptop on $I"
