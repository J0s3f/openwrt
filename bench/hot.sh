#!/bin/bash
# hot.sh WARMUP STEP PAIRS "A" "B" : long download, the router switches between A and B
. bench/sets.sh; V=$1; S=$2; N=$3
lib=$(sed -n "/^lib='/,/^'/p" radio/ab.sh | sed "s/^lib='//; s/^'\$//")
T=$((V+2*S*N+2))
{ echo "$lib"; echo "do1 $4; sleep $V"; for i in $(seq $N); do for w in A B; do [ $w = A ] && X=$4 || X=$5; echo "do1 $X; sleep 1; a=\"\$(sta1)\"; sleep $((S-1)); b=\"\$(sta1)\"; echo $w \$a \$b \$(chk B49 M1314)"; done; done; echo "do1 $4"; } | sed "s/^M=\/proc\/inicmeas/M=\/proc\/inicmeas; sta1() { iw dev \$(iw dev | awk '\/Interface\/{i=\$2} \/OPEN\/{print i}') station dump | awk '\/tx packets\/{p=\$3} \/tx retries\/{r=\$3} \/tx failed\/{f=\$3} \/signal:\/{s=\$2} \/tx bitrate\/{t=\$3} END{print p,r,f,s,t}'; }/" > bench/hot_router.sh
timeout $((T+20)) bash router.sh < bench/hot_router.sh > bench/hot_r.txt 2>bench/hot_err.txt &
(for i in $(seq $((T/4))); do netsh wlan show interfaces | iconv -f cp850 -t utf-8 | grep -E 'RSSI' | grep -oE '\-[0-9]+' | tr '\n' ' '; sleep 3.6; done > bench/hot_rssi.txt) &
timeout $((T+15)) python bench/curve2.py $IP $T $V $S; wait
awk '{printf "%s frames %d retries %.2f/frame lost %d Signal %s->%s rate %s->%s | %s %s\n",$1,$7-$2,($8-$3)/($7-$2),$9-$4,$5,$10,$6,$11,$12,$13}' bench/hot_r.txt; echo "router signal at the client: $(cat bench/hot_rssi.txt)"; head -3 bench/hot_err.txt
