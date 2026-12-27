# runs on the router: 6 s of UDP, frames/s, aggregates, busy time, back-pressure, then registers
M=/proc/inicmeas; r1() { echo "r $1 1" > $M; cat $M | tr -dc '0-9'; }; h() { printf '%x ' $(r1 $1); }
/tmp/fw/udpb 192.168.77.109 6 >/dev/null 2>&1 & sleep 1
for a in 10181720 10181724 10181728 1018172c 10181730 10181734 10181738 1018173c 10181710 1018170c 10181718 1018171c; do r1 $a >/dev/null; done; t0=$(r1 1f000010); sleep 3; t1=$(r1 1f000010)
echo "frames/s $(((t1-t0)/3)) | $(for a in 10181720 10181724 10181728 1018172c 10181730 10181734 10181738 1018173c; do v=$(r1 $a); echo -n "$((v%65536)) $((v/65536)) "; done) | CNT0-2 $(h 1018170c)$(h 10181710)$(h 10181714) | pausing $(cat /sys/module/rt2800eth/parameters/pauses)"
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); P=$(cat /sys/class/net/$D/phy80211/name); S=$(ls -d /sys/kernel/debug/ieee80211/$P/netdev:$D/stations/*/ | head -1); grep '^0 ' $S/aqm; head -8 $S/agg_status; cut -c1-110 $S/rc_stats | grep -E ' [ABCD] |  [ABCD]|P  '
