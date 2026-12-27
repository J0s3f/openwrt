# runs on the router: limits of the link to the chip with radio off
m() { echo "$1" > /proc/inicmeas; cat /proc/inicmeas; }
cpu() { a=$(head -1 /proc/stat); "$@"; b=$(head -1 /proc/stat); echo "$a $b" | awk '{for(i=2;i<=9;i++){d[i]=$(i+11)-$i;s+=d[i]} printf "   CPU free %d%%\n",100*d[5]/s}'; }
I=$(ubus call network.wireless status | grep -o 'phy1-ap[0-9]' | head -1); wifi down radio1; sleep 3; iw dev | grep -c ssid
for i in 1 2; do cpu m "tx 1514 30000"; cpu m "tx 124 30000"; m "gen 1500 20000"; m "gen 124 20000"; done
echo "-- larger Frames, Switch 16000"; swconfig dev switch0 set max_length 3; sleep 1; m "rtt 20 1"
for l in 1518 1522 1536 1576 1600 1800 2040; do m "tx $l 2000"; m "gen $l 200"; done
echo "-- switch back to normal"; swconfig dev switch0 set max_length 1; m "tx 1514 2000"; for l in 1518 1532 1536 1576; do m "tx $l 2000"; done
wifi up radio1; for i in $(seq 25); do sleep 1; [ $(iw dev | grep -c ssid) -ge 3 ] && break; done; iw dev | grep -c ssid; dmesg | grep -E 'rt2800eth wifi:|WARN|Oops|WATCHDOG' | grep -v mode | tail -3
