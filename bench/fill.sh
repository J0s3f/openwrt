# runs on the router: fill level of the transmit queue in the chip (CTX-DTX), 250 samples, and the delay
M=/proc/inicmeas; D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); b() { cat /sys/class/net/$D/statistics/tx_bytes; }
echo 7 > /sys/module/rt2800eth/parameters/shift
f() { read u0 x </proc/uptime; b0=$(b); i=0; while [ $i -lt 250 ]; do i=$((i+1)); echo 'r 10180230 4' > $M; cat $M | tr '\n' ' '; echo; done > /tmp/fill; b1=$(b); read u1 x </proc/uptime
awk -v n="$1" -v b=$((b1-b0)) -v u0=$u0 -v u1=$u1 '{m=$2; d=($3-$4+m)%m; s+=d; if(d==0)z++; else if(d<8)k++; else if(d<32)h++; else g++} END{printf "%s: %.0f Mbit/s, %.1f s | mean %.1f idle %d%% 1-7 %d%% 8-31 %d%% ab32 %d%%\n",n,b*8/1e6/(u1-u0),u1-u0,s/NR,z*100/NR,k*100/NR,h*100/NR,g*100/NR}' /tmp/fill; }
head -c0 /dev/null; for r in 1 2 3; do f TCP; ping -c 20 -i 0.1 -q 192.168.77.109 2>/dev/null | tail -1; /tmp/fw/udpb 192.168.77.109 5 >/dev/null 2>&1 & sleep 1; f TCP+UDP; sleep 3; done; tail -1 /tmp/fill
