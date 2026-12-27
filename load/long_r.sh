# on the router: long_r.sh IDX SEC SIZE KBIT POWER PROG ; one line per second: beacons sent, results, station
w=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}' | head -1); F=/sys/kernel/debug/ieee80211/${w%-*}/rc/fixed_rate_idx; B=/sys/module/fwstat/parameters
rmmod fwstat 2>/dev/null; insmod /tmp/fwstat.ko ver=1 words=18; for k in 1 2 3 4 5 6; do sleep 1; cat /proc/fwstat >/dev/null 2>&1 && break; done
iw phy ${w%-*} set txpower fixed $5; echo $1 > $F
rd() { echo $1 > $B/base; echo $2 > $B/words; cat /proc/fwstat; }
rd 0x1018170c 1 >/dev/null; echo "T $(cut -d' ' -f1 /proc/uptime) start"; $6 192.168.77.109 $2 $3 $4 > /tmp/udp.out 2>&1 &
i=0; while [ $i -lt $(($2 + 5)) ]; do sleep 1
 b=$(rd 0x1018170c 1); s=$(rd 0x1f000010 18)
 echo "$i beacons $((b >> 16)) fail $((b & 65535)) $(echo $s | awk '{printf "TX %d DROP %d OLD %d PAUSE %d",$1,$3,$14,$15}') $(iw dev $w station dump | awk '/inactive/{printf "inactive %s ",$3} /tx failed/{printf "txfailed %s ",$3} /signal:/{printf "sig %s",$2} END{if(NR==0)printf "no station"}')"
 i=$((i+1)); done; echo 4294967295 > $F; iw phy ${w%-*} set txpower auto; rmmod fwstat
