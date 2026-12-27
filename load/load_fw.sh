# load_fw.sh BIN|alt: another firmware for the chip, with the installed modules; the flash stays as it is
cd "$(dirname "$0")/.."; . bench/fw.sh
[ "$1" = alt ] && P=' ' || { P=/tmp/r3; timeout 20 ssh -T $SSHO root@192.168.1.1 'mkdir -p /tmp/r3; cat > /tmp/r3/rt3352-radio-1.bin' < $1; }
{ echo "echo -n '$P' > /sys/module/firmware_class/parameters/path"; cat <<'X'
rmmod fwstat 2>/dev/null; wifi down; sleep 2; rmmod rt2800eth; dmesg -c >/dev/null; insmod /lib/modules/$(uname -r)/rt2800eth.ko; for i in $(seq 30); do sleep 1; dmesg | grep -q "RF chipset 000c" && break; done; (wifi up >/dev/null 2>&1 &); for i in $(seq 40); do sleep 1; iw dev | grep -q OPEN && ip -4 addr | grep -q 77.1/ && break; done; /etc/init.d/dnsmasq restart 2>/dev/null; /etc/init.d/firewall reload 2>/dev/null; dmesg | grep -iE "firmware is running|cannot|version"
X
} | timeout 110 bash router.sh
con && echo "laptop on $I"
