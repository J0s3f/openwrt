# watch.sh SEC : download/upload in turns and radio counters every second
cd "$(dirname "$0")/.."; echo 'touch /tmp/wach' | timeout 8 bash router.sh; : > bench/wach.txt
(timeout $(($1+20)) bash router.sh < bench/watch_r.sh > bench/wach_r.txt 2>&1) & e=$(( $(date +%s)+$1 ))
while [ $(date +%s) -lt $e ]; do for r in down up; do echo "$(date +%T) $r $(timeout 25 python speed.py 192.168.77.109 5 $r 2>/dev/null | tr -dc '0-9.')" >> bench/wach.txt; done; done
echo 'rm -f /tmp/wach' | timeout 8 bash router.sh; wait; paste -d' ' -s bench/wach.txt | sed 's/ \([0-9:]*\) down/\n\1 down/g'
