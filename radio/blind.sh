#!/bin/bash
# blind.sh IP RUNS : downloads of 5 s; in a bad phase (failed>40) calibrate the VCO or do nothing, in turns
IP=$1; eval "$(sed -n "/^lib='/,/^run()/p" "$(dirname "$0")/ab.sh")"; n=0; act=-; read a b c d <<<"$(run sta)"
for i in $(seq $2); do R=$(timeout 20 python speed.py $IP 5 down 2>&1 | tail -1 | grep -oE '[0-9.]+ Mbit')
 read e f g h <<<"$(run sta)"; F=$((g-c)); echo "$(date +%T) after[$act] ${R:-stopped} Frames $((e-a)) retries $((f-b)) failed $F Signal $h"; act=-
 if [ $F -gt 40 ]; then n=$((n+1)); [ $((n%2)) = 1 ] && act=SHAM || act=VCO; read a b c d <<<"$(run "do1 $act; sta")"; else a=$e; b=$f; c=$g; fi
done
