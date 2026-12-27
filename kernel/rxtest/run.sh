# on the router: sh rxtest.sh TEST VID ; /tmp/rxtest.ko must exist
dmesg -c > /dev/null
insmod /tmp/rxtest.ko test=$1 vid=$2 learn=${3:-0} 2>/dev/null
sleep 8
echo "--- $1 vid=$2 chip-address=${3:-0}: $(dmesg | grep -cE 'radio firmware crashed') resets, $(dmesg | grep -c 'rxtest: survived') survived"
dmesg | grep -iE "rxtest|rt2800eth|skb_over|oops|bug:|warn" | cut -c1-110
