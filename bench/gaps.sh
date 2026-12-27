# runs on the router: what the chip does in short and long gaps, 3 s each
M=/proc/inicmeas; g() { for a in 1f000010 1f000040 1f00006c 1f000070 1f000074 1f000078 1f00007c 1f000080 1f000084 1f000088; do echo "r $a 1" > $M; cat $M | tr -dc '0-9'; echo -n ' '; done; }
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); b() { cat /sys/class/net/$D/statistics/tx_bytes; }
q() { iw dev $D station dump | awk '/tx retries/{t=$3} /tx packets/{p=$3} /tx bitrate/{x=$3} /signal:/{s=$2} END{print p,t,x,s}'; }
i=0; while [ $i -lt 10 ]; do i=$((i+1)); a=$(g); b0=$(b); q0=$(q); sleep 3; e=$(g); b1=$(b); q1=$(q); echo "$a $e $q0 $q1" | awk -v m=$(((b1-b0)*8/3000000)) '{n=10; for(k=1;k<=n;k++)d[k]=$(k+n)-$k; t=30000; printf "%3d Mbit/s %5d/s retries %d%% rate %s sig %s| nothing to send %d%% | short: send %d%% received %d%% silent %d%% | long: send %d%% received %d%% silent %d%%\n",m,d[1]/3,($26-$22)*100/($25-$21+1),$27,$28,d[2]/t,d[3]/t,d[4]/t,d[6]/t,d[7]/t,d[8]/t,d[10]/t}'; done
