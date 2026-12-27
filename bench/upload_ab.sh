#!/bin/bash
# upload_ab.sh ROUNDS SEC BUILD... : builds in turns, 2 uploads each
N=$1; S=$2; shift 2
for r in $(seq $N); do for v in "$@"; do rm -f bench/new/*; cp bench/$v/*.ko bench/new/; bash bench/load_driver.sh new >/dev/null 2>&1
 for k in 1 2 3 4; do A=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tr -d '\r' | tail -1); case $A in 192.168.77.*) break;; esac; done
 for i in 1 2; do timeout $((S+15)) python bench/up.py $S $v; sleep 3; done; done; done | tee -a bench/upload_ab.txt; echo END
