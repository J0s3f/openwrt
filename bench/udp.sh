#!/bin/bash
# udp.sh NAME COUNT : UDP upload, counted at the interface of the router; then a TCP upload
for i in $(seq $2); do
 (sleep 2; cat <<'X' | timeout 15 bash router.sh
D=$(ip -4 addr | awk '/192.168.77.1\//{print $NF}'); f=/sys/class/net/$D/statistics; a=$(cat $f/rx_bytes); p=$(cat $f/rx_packets); read t x </proc/uptime; sleep 6; b=$(cat $f/rx_bytes); q=$(cat $f/rx_packets); read u x </proc/uptime; echo "$D $a $b $t $u $p $q" | awk '{printf "UDP arrived %.1f Mbit/s (%d packets/s)\n",($3-$2)*8/($5-$4)/1e6,($7-$6)/($5-$4)}'
X
 ) > bench/udp.out & o=$(python bench/udp.py 9.5); wait; sleep 2
 echo "$(date +%T) $1 $o $(cat bench/udp.out) | TCP $(python speed.py 192.168.77.109 8 up | tr -dc '0-9.')"; sleep 2; done
