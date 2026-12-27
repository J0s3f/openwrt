# slow.sh IDX CATS SIZE KBIT SEC: runs on the router; fixed rate, one line per second
w=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}' | head -1); F=/sys/kernel/debug/ieee80211/${w%-*}/rc/fixed_rate_idx
lsmod | grep -q fwstat || insmod /tmp/fwstat.ko ver=1 words=20
echo $1 > $F; $2 192.168.77.109 $5 $3 $4 > /tmp/udp.out 2>&1 &
i=0; while [ $i -lt $(($5 + 6)) ]; do
 set -- $1 $2 $3 $4 $5; S=$(cat /proc/fwstat 2>/dev/null); O=$(cut -d, -f10,11 /sys/module/rt2800eth/parameters/own)
 echo "$i $(echo $S | awk '{printf "TX %d DROP %d FULL %d LOST %d OLD %d PAUSE %d MAX %d PROOF %d OK %d FAIL %d",$1,$3,$9,$11,$14,$15,$16/200,$17,$19,$20}') own $O $(iw dev $w station dump | awk '/inactive/{printf "inactive %s ",$3} /tx failed/{printf "txfailed %s",$3}')"
 i=$((i+1)); sleep 1; done; echo 4294967295 > $F; cat /tmp/udp.out
