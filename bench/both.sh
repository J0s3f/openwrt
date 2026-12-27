#!/bin/bash
# both.sh NAME COUNT : 10 s download, 10 s upload, 5 s pause each time
. bench/sets.sh
for k in 1 2 3 4; do A=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tr -d '\r' | tail -1); case $A in 192.168.77.*) break;; esac; done
for i in $(seq $2); do echo "$(date +%T) $1 $(timeout 35 python speed.py $IP 10 both 2>&1 | tr -s '\r\n ' ' ')"; sleep 5; done | tee -a bench/both.txt
