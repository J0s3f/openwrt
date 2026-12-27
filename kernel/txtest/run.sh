dmesg -c > /dev/null
for l in 0 0 1; do insmod /tmp/txtest.ko learn=$l 2>/dev/null; sleep 2; done
dmesg | grep -iE "txtest|rt2800eth|oops" | cut -c1-110
