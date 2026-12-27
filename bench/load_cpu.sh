#!/bin/bash
# load_cpu.sh : 20 s upload and the CPU load of the router (without a capture)
. bench/sets.sh
(sleep 5; timeout 25 bash router.sh <<'X'
c() { awk '/^cpu /{print $2,$4,$5,$8}' /proc/stat; }
n() { cat /sys/class/net/eth0/statistics/rx_packets; }
a=$(c); x=$(n); sleep 10; b=$(c); y=$(n); echo $a $b | awk '{u=$5-$1;s=$6-$2;i=$7-$3;q=$8-$4;t=u+s+i+q;printf "CPU: user %d%% kernel %d%% Softirq %d%% free %d%%\n",u*100/t,s*100/t,q*100/t,i*100/t}'; echo "eth0 rx/s $(((y-x)/10))"
X
) & timeout 40 python speed.py $IP 18 up; wait
