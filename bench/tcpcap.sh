#!/bin/bash
# tcpcap.sh NAME : capture 8 s of upload on the router (headers only)
(echo 'D=$(ip -4 addr | awk "/192.168.77.1\//{print \$NF}"); [ -d /sys/class/net/$D/brif ] && D=$(ls /sys/class/net/$D/brif | head -1); timeout 11 tcpdump -B 4096 -s 90 -ni $D -w - port 5002 2>/dev/null' | timeout 25 bash router.sh > bench/tcp-$1.pcap) & sleep 2; python bench/up.py 8 $1; wait; ls -l bench/tcp-$1.pcap | cut -d' ' -f5
