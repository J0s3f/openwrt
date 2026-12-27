# loads the firmware in $1 (empty = image) into the chip
{ [ -n "$P" ] && echo -n "$P" || printf '\0'; } > /sys/module/firmware_class/parameters/path
echo wifi > /sys/bus/platform/drivers/rt2800eth/unbind; sleep 1; dmesg -c >/dev/null
echo wifi > /sys/bus/platform/drivers/rt2800eth/bind
for i in $(seq 25); do sleep 1; [ $(iw dev | grep -c ssid) -ge 3 ] && break; done; echo "SSIDs $(iw dev | grep -c ssid)"; dmesg | grep -E 'rt2800eth wifi:' | grep -v mode
[ $(iw dev | grep -c ssid) -ge 3 ] || { (wifi up radio1 &); for i in $(seq 25); do sleep 1; [ $(iw dev | grep -c ssid) -ge 3 ] && break; done; echo "after wifi up: SSIDs $(iw dev | grep -c ssid)"; }
