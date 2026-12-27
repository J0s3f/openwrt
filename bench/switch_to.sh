#!/bin/bash
# switch_to.sh vendor|own : change the firmware and connect the client
ok() { for i in 1 2 3 4 5 6; do echo 'touch /tmp/vlan-ok; echo ok' | timeout 10 bash router.sh | grep -q ok && break; sleep 3; done; }
[ $1 = vendor ] && { timeout 60 bash router.sh < vendor/on.sh >/dev/null; timeout 15 bash router.sh < vendor/vlan.sh; sleep 12; ok; }
[ $1 = own ] && { timeout 30 bash router.sh < vendor/vlan_undo.sh; sleep 13; ok; bash bench/load_driver.sh new >/dev/null 2>&1; }
for k in 1 2 3 4; do I=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tr -d '\r' | tail -1); case $I in 192.168.77.*) break;; esac; done; echo "$1 $I"
