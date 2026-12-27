# abba.sh A B ROUNDS : throughput TCP down/up and UDP with two firmwares in turn
cd "$(dirname "$0")/.."; . bench/fw.sh; L="$1 $2 $2 $1"
for r in $(seq $3); do for f in $L; do bash load/load_fw.sh load/$f.bin >/dev/null; ok; echo 'pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 10 bash router.sh; con; sleep 2
 a=$(timeout 40 python speed.py 192.168.77.109 10 2>&1 | tr -dc '0-9. \n' | tr '\n' ' '); u=$({ echo 'set -- 6 1400 40000'; cat load/load_r.sh; } | timeout 40 bash router.sh | grep -oE '^TX=[0-9]+|MAXLOOP=[0-9]+|MISFIT=[0-9]+|failed:.*' | tr '\n\t' '  '); echo "$f down/up $a $u"; done; done
