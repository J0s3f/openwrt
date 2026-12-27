#!/bin/bash
# soak test: soak.sh MINUTES ; load in both directions and register reads, stops at a failure
E=$(( $(date +%s) + $1*60 )); n=0; echo "Start $(date +%T)"
while [ $(date +%s) -lt $E ]; do
 IP=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File wcon.ps1 | tr -d '\r')
 (timeout 25 python speed.py $IP 10 both 2>&1 | tail -2 | tr '\n' ' ') & 
 timeout 28 bash router.sh <<'X' > soak.last 2>&1
ip link add link eth0 name eth0.3 type vlan id 3 2>/dev/null; ip link set eth0.3 up; i=0
while [ $i -lt 60 ]; do /tmp/fw/inicctl eth0.3 r 0x1f000010 9 >/tmp/a1 2>&1; /tmp/fw/inicctl eth0.3 r 0x10181720 8 >/tmp/a2 2>&1; /tmp/fw/inicctl eth0.3 r 0x10180438 1 >/tmp/a3 2>&1; grep -q "no answer" /tmp/a1 /tmp/a2 /tmp/a3 && echo "no answer $(cut -d' ' -f1 /proc/uptime)"; usleep 100000 2>/dev/null || sleep 1; i=$((i+1)); [ $i -ge 18 ] && ! which usleep >/dev/null && break; done
ip link del eth0.3; tr '\n' ' ' < /tmp/a1; dmesg | grep -E 'does not answer|crashed|is running|WARN|Oops|BUG' | tail -2; free | sed -n 2p
X
 wait; n=$((n+1)); echo "$(date +%T) #$n $(grep -c 'no answer' soak.last) $(tr -s '\n ' ' ' < soak.last | tail -c 330)"
done; echo "end $(date +%T)"
