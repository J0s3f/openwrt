# runs on the router: receive errors and duplicates for 7 s
M=/proc/inicmeas; c=0; p=0; f=0; l=0; o=0; d=0; n=0; E=$(($(cut -d. -f1 /proc/uptime)+7))
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); r0=$(cat /sys/class/net/$D/statistics/rx_packets); head -1 /proc/stat > /tmp/s0
ls /proc/net/dev >/dev/null; e0=$(cat /sys/class/net/eth0/statistics/rx_packets)
while [ $(cut -d. -f1 /proc/uptime) -lt $E ]; do echo "r 10181700 3" > $M; read a b x < $M; c=$((c+(a&65535))); p=$((p+(a>>16&65535))); f=$((f+(b&65535))); l=$((l+(b>>16&65535))); d=$((d+(x&65535))); o=$((o+(x>>16&65535))); n=$((n+1)); done 2>/dev/null
r1=$(cat /sys/class/net/$D/statistics/rx_packets); e1=$(cat /sys/class/net/eth0/statistics/rx_packets); head -1 /proc/stat | cat /tmp/s0 - | awk 'NR==1{for(i=2;i<9;i++)a[i]=$i} NR==2{for(i=2;i<9;i++){d[i]=$i-a[i];s+=d[i]} printf "idle %d%% ",100*d[5]/s}'
echo "packets $((r1-r0)) eth $((e1-e0)) CRC $c PHY $p falseCCA $f PLCP $l double $d overflow $o (n=$n)"; iw dev $D station dump | grep -E 'rx bitrate|rx drop|signal:' | tr -d '\n'; echo
