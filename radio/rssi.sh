# rssi.sh : signal at the laptop at rest and under load
rs() { for i in $(seq $2); do echo -n "$(netsh.exe wlan show interfaces | tr -d '\r' | awk '/RSSI/{print $3}') "; sleep 1; done; echo "<- $1 $(date +%s)"; }
coproc E { timeout 200 ssh -o BatchMode=yes pi@esp-host 'timeout 200 python3 /tmp/esprun.py /dev/ttyACM0' 2>/dev/null; }
c() { while read -r -t 45 l <&${E[0]}; do [ "$l" = "#" ] && break; echo "   S3 $l" | cut -c1-60; done; }
echo "C N65U-OWE-Test" >&${E[1]}; c; rs rest 8
for k in 1; do echo "T 22" >&${E[1]}; sleep 2; rs Last 14; c; rs rest 10; done; exec {E[1]}>&-
