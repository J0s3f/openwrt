#!/bin/bash
# reload.sh FROM TO : load the driver again, connect, 6 s up / 10 s down, save aggregates and registers
. bench/sets.sh
for n in $(seq $1 $2); do
timeout 50 bash router.sh > bench/reg/load_$n.log 2>&1 <<'X'
rmmod inicmeas; wifi down radio1; sleep 1; rmmod rt2800eth; sleep 1; modprobe rt2800eth; sleep 2; wifi up radio1
for i in $(seq 30); do iw dev | grep -q OPEN && break; sleep 1; done; insmod /tmp/fw/inicmeas.ko; iw dev | grep -c OPEN
X
sleep 2; netsh wlan disconnect interface=WiFi >/dev/null; for k in 1 2 3; do A=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tr -d '\r' | tail -1); case $A in 192.168.77.*) break;; esac; done
(echo T=17; cat bench/agg.sh) | timeout 35 bash router.sh > bench/reg/agg$n.txt 2>&1 &
sleep 1; U=$(timeout 20 python speed.py $IP 6 up | tail -1); D=$(timeout 25 python bench/curve.py $IP 10 | tail -1); wait
timeout 40 bash router.sh < bench/dump_own.sh > bench/reg/own$n.txt 2>&1
echo "$(date +%T) load $n $A $U | $D | $(sed -n 5p bench/reg/agg$n.txt) | $(tail -1 bench/reg/agg$n.txt) | $(grep -E '^(R24|R31|R17|R23|B49|B66) ' bench/reg/own$n.txt | tr '\n' ' ')" | tee -a bench/reload.txt
done
