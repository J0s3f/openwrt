# threads.sh down|up : which threads need CPU during a transfer, and packets/s
cd "$(dirname "$0")/.."
(timeout 30 python -P speed.py 192.168.77.109 16 $1 &); sleep 2
cat <<'X' | timeout 25 bash router.sh
D=$(iw dev | awk '/Interface/{i=$2} /OPEN-Test/{print i}')
st(){ iw dev $D station dump | awk '/tx packets/{a=$3}/rx packets/{b=$3}/tx retries/{c=$3}END{print a,b,c}'; awk '/10100000.eth/{print $2}' /proc/interrupts; awk '/^softirq/{print $5,$8,$11}' /proc/stat; cut -d' ' -f1 /proc/uptime; }
A=$(st); top -b -d 5 -n 2 | awk '/^Mem/{n++} n==2' | head -12; B=$(st)
echo $A $B | awk '{t=$15-$7; n=8; printf "s %.1f  tx/s %d rx/s %d wdh/s %d irq/s %d netrx/s %d tasklet/s %d\n", $16-$8, ($9-$1)/($16-$8),($10-$2)/($16-$8),($11-$3)/($16-$8),($12-$4)/($16-$8),($13-$5)/($16-$8),($14-$6)/($16-$8)}'
X
wait
