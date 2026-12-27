# air.sh rd|nd : what happens on the air: aggregate sizes, rates, radio buffer
cd "$(dirname "$0")/.."
cat > bench/air_r.sh <<'X'
M=/proc/inicmeas; r() { echo "r $1 $2" > $M; cat $M | tr '\n' ' '; }
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); S=02:00:00:00:00:11; P=$(cat /sys/class/net/$D/phy80211/name)
sleep 3; r 10181720 8 >/dev/null; a="$(r 10181720 8)"; r 10181740 8 >/dev/null
for i in 1 2 3 4; do sleep 1; echo "AGG $(r 10181720 8)"; iw dev $D station get $S | awk '/tx bitrate/{print "RATE",$0} /tx retries/{print} /tx packets/{print}'; done
cat /sys/kernel/debug/ieee80211/$P/netdev:$D/stations/$S/rc_stats | grep -E 'best|[ABCDP] ' | head -30
printf 'CCA %s\n' "$(r 10181130 4)"
X
(timeout 25 bash router.sh < bench/air_r.sh > bench/b.out 2>&1) & sleep 1.5; case $1 in rd) python speed.py 192.168.77.109 9 down;; nd) python bench/forward.py 9 down;; esac; wait; cat bench/b.out
