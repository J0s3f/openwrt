# seconds3.sh N up|down : Mbit/s at eth0 and CPU shares every second, with N connections
cd "$(dirname "$0")/.."; (sleep 3; timeout 30 python -P bench/more.py $1 9 $2 > bench/sek3.tmp 2>&1) &
cat <<'X' | timeout 40 bash router.sh
g(){ awk '/^cpu /{print $2+$3,$4,$5,$7,$8,$2+$3+$4+$5+$6+$7+$8}' /proc/stat; cat /sys/class/net/eth0/statistics/rx_bytes /sys/class/net/eth0/statistics/rx_packets /sys/class/net/eth0/statistics/rx_dropped; awk '/10100000.eth/{print $2}' /proc/interrupts; }
p=$(g); for i in 1 2 3 4 5 6 7 8 9 10 11 12 13; do sleep 1; q=$(g); echo $p $q | awk '{d=$16-$6; printf "%5.0f Mbit/s  %5d pkt  free %3d%% sirq %3d%% sys %3d%% user %2d%%  dropped %d irq %d\n", ($17-$7)*8/1e6, $18-$8, ($13-$3)*100/d, ($15-$5)*100/d, ($12-$2)*100/d, ($11-$1)*100/d, $19-$9, $20-$10}'; p=$q; done
X
wait; cat bench/sek3.tmp
