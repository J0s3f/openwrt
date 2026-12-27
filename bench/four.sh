# four.sh ["rd ru nd nu"] : record every second, started before the load
cd "$(dirname "$0")/.."
for t in ${1:-rd ru nd nu}; do case $t in rd) c="speed.py 192.168.77.109 8 down";; ru) c="speed.py 192.168.77.109 8 up";; nd) c="bench/forward.py 8 down";; nu) c="bench/forward.py 8 up";; esac
(sed 's/${N:-9}/11/' bench/seconds.sh | timeout 25 bash router.sh > bench/b.out 2>&1) & sleep 3; python $c; wait; cat bench/b.out; done
