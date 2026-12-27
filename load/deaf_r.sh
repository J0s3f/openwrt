# deaf_r.sh ACTION WAIT: slow load until the radio is deaf, then stop the load, ACTION, and see when it hears again
w=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}' | head -1); P=${w%-*}; D=/sys/kernel/debug/ieee80211/$P; F=$D/rc/fixed_rate_idx
iw phy $P interface add mon2 type monitor flags control otherbss; ip link set mon2 up; M=02:00:00:00:00:11
echo 257 > $F; echo "load on"; /tmp/fw/udpq 192.168.77.109 60 1000 4000 >/dev/null 2>&1 & L=$!
z=0; while [ $z -lt 1 ]; do set -- "$1" $2; r=$(/tmp/fw/rxlisten mon2 1 $M); case "$r" in *"ack 0@0 neighbour-beacons 0@0"*) z=1;; esac; echo "$r"; done
kill $L; echo 4294967295 > $F; echo "deaf, load off, action $1"
case $1 in reset) echo 1 > $D/reset;; reload) iw dev mon2 del; rmmod rt2800eth; modprobe rt2800eth; for i in 1 2 3 4 5 6 7 8 9 10 11 12; do sleep 1; dmesg | tail -20 | grep -q "RF chipset 000c" && break; done; echo "module loaded again"; wifi up >/dev/null 2>&1; echo "wifi up done";; esac
[ $1 = reload ] || /tmp/fw/rxlisten mon2 $2 $M; [ $1 = reload ] && sleep $2; iw dev mon2 del 2>/dev/null; dmesg | tail -3
