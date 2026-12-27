# runs on the router: queues in the driver, the ring and the radio memory during a download
M=/proc/inicmeas; D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); b() { cat /sys/class/net/$D/statistics/tx_bytes; }
Q=$(ls /sys/kernel/debug/ieee80211/*/rt2800eth/queue/queue); [ -n "$1" ] && echo $1
f() { read u0 x </proc/uptime; b0=$(b); i=0; while [ $i -lt 120 ]; do i=$((i+1)); echo 'r 10180438 1' > $M; read p < $M; a=$(awk '$1==16{print $2}' $Q); echo "$a $p"; done > /tmp/fill; b1=$(b); read u1 x </proc/uptime
awk -v n="$1" -v b=$((b1-b0)) -v u0=$u0 -v u1=$u1 '{d=$1; s+=d; if(d==0)z++; else if(d<16)k++; else if(d<64)h++; else g++; p=$2; q=int(p/65536)%256; q1=int(p/256)%256; q0=p%256; s0+=q0; s1+=q1; s2+=q; if(q0+q1+q==0)e++} END{printf "%s: %.0f Mbit/s | driver mean %.0f idle %d%% 1-15 %d%% 16-63 %d%% ab64 %d%% | radio memory %.1f %.1f %.1f idle %d%%\n",n,b*8/1e6/(u1-u0),s/NR,z*100/NR,k*100/NR,h*100/NR,g*100/NR,s0/NR,s1/NR,s2/NR,e*100/NR}' /tmp/fill; }
for r in 1 2 3; do f TCP; /tmp/fw/udpb 192.168.77.109 6 >/dev/null 2>&1 & sleep 1; f TCP+UDP; sleep 3; done; tail -2 /tmp/fill
