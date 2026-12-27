#!/bin/bash
# block.sh ROUNDS : vendor and own firmware in turns, the order changes with each round;
# per block 3x (10 s upload, 5 s pause, 10 s download, 5 s pause)
con() { for k in 1 2 3 4; do I=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tr -d '\r' | tail -1); case $I in 192.168.77.*) break;; esac; done; }
ok() { for i in 1 2 3 4 5 6; do echo 'touch /tmp/vlan-ok; echo ok' | timeout 10 bash router.sh | grep -q ok && break; sleep 3; done; }
vendor() { timeout 60 bash router.sh < vendor/on.sh | tail -1; timeout 15 bash router.sh < vendor/vlan.sh; sleep 12; ok; }
own() { timeout 30 bash router.sh < vendor/vlan_undo.sh; sleep 13; ok; bash bench/load_driver.sh new | grep -c ssid; }
measure() { con; for i in 1 2 3; do u=$(timeout 30 python speed.py 192.168.77.109 10 up | tr -dc '0-9.'); sleep 5; d=$(timeout 30 python speed.py 192.168.77.109 10 down | tr -dc '0-9.'); sleep 5; echo "$(date +%T) VALUE $1 up $u down $d"; done; }
Z=own; for r in $(seq $1); do
 if [ $((r%2)) = 1 ]; then F="own vendor"; else F="vendor own"; fi
 for f in $F; do [ $f != $Z ] && { $f; Z=$f; }; measure $f; done; done
[ $Z = vendor ] && own; echo END
