# prof4.sh nu|nd|d4|u4|up|down : profile in groups, forwarded or to the router
cd "$(dirname "$0")/.."; . bench/fw.sh; W=bench/prof
timeout 10 ssh -T $SSHO root@192.168.1.1 'cat > /tmp/epcprof.ko' < bin/epcprof.ko
case $1 in nd) c='bench/forward.py 11 down';; nu) c='bench/forward.py 11 up';; d4) c="bench/more.py 4 11 down";; u4) c="bench/more.py 4 11 up";; *) c="speed.py ${2:-192.168.77.109} 11 $1";; esac
(sleep 4; python $c) &
cat <<'Y' | timeout 40 bash router.sh > $W/prof.txt; wait
W1(){ while :; do a=$(cat /sys/class/net/eth0/statistics/[rt]x_bytes | awk "{s+=\$1}END{printf \"%.0f\",s/1000}"); sleep 1; b=$(cat /sys/class/net/eth0/statistics/[rt]x_bytes | awk "{s+=\$1}END{printf \"%.0f\",s/1000}"); [ $((b-a)) -gt 1200 ] && break; done; sleep 1; }
Q(){ awk '/^cpu /{printf "%s %s ", $5, $2+$3+$4+$5+$6+$7+$8}' /proc/stat; cat /sys/class/net/eth0/statistics/[rt]x_bytes | tr '\n' ' '; cut -d' ' -f1 /proc/uptime; }
W1; insmod /tmp/epcprof.ko; A=$(Q); sleep 4; B=$(Q); echo $A $B | awk '{t=$10-$5; printf "window %.1f s: free %d%%, eth0 in %.0f out %.0f Mbit/s\n", t, ($6-$1)*100/($7-$2), ($8-$3)*8/t/1e6, ($9-$4)*8/t/1e6}' >&2; sleep 1; cat /proc/modules > /tmp/mods; cat /proc/epcprof; rmmod epcprof
Y
echo 'cat /tmp/mods' | timeout 10 bash router.sh > $W/mods.txt
bash bench/prof/eval.sh groups
