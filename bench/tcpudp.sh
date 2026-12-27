# runs on the router: TX per second with TCP alone and with on additional UDP stream
M=/proc/inicmeas; r1() { echo "r $1 1" > $M; cat $M | tr -dc '0-9'; }
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); b() { cat /sys/class/net/$D/statistics/tx_bytes; }
m() { r1 10181130 >/dev/null; r1 10181134 >/dev/null; t0=$(r1 1f000010); b0=$(b); read u0 x </proc/uptime; sleep 3; t1=$(r1 1f000010); b1=$(b); read u1 x </proc/uptime; echo "$1: $(((b1-b0)*8/3000000)) Mbit/s, $(((t1-t0)/3)) frames/s, CPU idle $(awk '/^cpu /{print $5}' /proc/stat)"; }
for r in 1 2 3 4 5 6; do m TCP; /tmp/fw/udpb 192.168.77.109 5 >/dev/null 2>&1 & sleep 1; m "TCP+UDP"; sleep 2; done
