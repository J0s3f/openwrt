#!/bin/bash
# load_driver.sh DIR|new|old : DIR has the modules (and rt3352-radio-1.bin), new = builds/new, replace the driver in RAM (old = the one in the flash)
cd "$(dirname "$0")/.."; . ./config.sh
case $1 in old) Q=;; new) Q=builds/new;; *) Q=$1;; esac
[ -n "$Q" ] && { tar -C $Q --mode=755 -cf - . | timeout 20 ssh $SSHO root@192.168.1.1 'rm -rf /tmp/new; mkdir -p /tmp/new; tar -C /tmp/new -xf -'; }
timeout 20 ssh $SSHO root@192.168.1.1 'cat > /tmp/inicmeas.ko' < bin/inicmeas.ko
timeout 20 ssh $SSHO root@192.168.1.1 'cat > /tmp/n65mtu.ko; lsmod | grep -q n65mtu || insmod /tmp/n65mtu.ko' < bin/n65mtu.ko
{ [ -n "$Q" ] && echo "D=/tmp/new" || echo 'D=/lib/modules/$(uname -r)'; cat <<'X'
swconfig dev switch0 set max_length 2; swconfig dev switch0 set apply; wifi down; sleep 1; rmmod inicmeas 2>/dev/null
for m in rt2800eth rt2800pci rt2800soc rt2800mmio rt2x00pci rt2800lib rt2x00mmio rt2x00lib; do rmmod $m || echo "rmmod $m"; done
dmesg -c >/dev/null
F=/sys/module/firmware_class/parameters/path; if ls $D/rt3352-radio*.bin >/dev/null 2>&1; then echo -n $D > $F; else echo -n ' ' > $F; fi
insmod $D/rt2x00lib.ko && insmod $D/rt2x00mmio.ko && insmod $D/rt2800lib.ko && insmod $D/rt2800mmio.ko && insmod $D/rt2800soc.ko && insmod $D/rt2800eth.ko && insmod /tmp/inicmeas.ko
(wifi up >/dev/null 2>&1 &); for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do sleep 1; [ $(iw dev | grep -c ssid) -ge 3 ] && break; done
iw dev | grep ssid; dmesg | grep -iE 'rt2800|rt2x00|phy|warn|bug' | tail -12
X
} | timeout 70 bash router.sh
