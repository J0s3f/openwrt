#!/bin/bash
# restarts.sh NAME COUNT : restart only the radio chip, then 15 s of load; result of each start in bench/restarts.txt
. bench/sets.sh
for i in $(seq $2); do
 echo 'echo wifi > /sys/bus/platform/drivers/rt2800eth/unbind; sleep 1; echo wifi > /sys/bus/platform/drivers/rt2800eth/bind; for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25; do sleep 1; [ $(iw dev | grep -c ssid) -ge 3 ] && break; done; [ $(iw dev | grep -c ssid) -ge 3 ] || { (wifi up radio1 >/dev/null 2>&1 &); sleep 12; }' | timeout 60 bash router.sh >/dev/null 2>&1
 for k in 1 2 3; do A=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tr -d '\r' | tail -1); case $A in 192.168.77.*) break;; esac; done
 K=$(timeout 40 python bench/curve.py $IP 16 2>&1 | tail -1)
 R=$(echo 'W=$(iw dev | awk "/Interface/{i=\$2} /OPEN/{print i}"); iw dev $W station dump | awk "/tx packets/{p=\$3} /tx retries/{r=\$3} /tx failed/{f=\$3} END{printf \"%d frames, %d%% repeated, %d lost\",p,r*100/(p+1),f}"' | timeout 15 bash router.sh)
 echo "$(date +%T) $1-$i | $K | $R" | tee -a bench/restarts.txt
done
