# runs on the router: UDP download with rates, retries and aggregates
M=/proc/inicmeas; r() { echo "r $1 $2" > $M; cat $M | tr '\n' ' '; }
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); S=02:00:00:00:00:11; P=$(cat /sys/class/net/$D/phy80211/name)
st() { iw dev $D station get $S | awk '/tx packets/{p=$3} /tx retries/{r=$3} /tx failed/{f=$3} /tx bitrate/{b=$5$6} END{print p,r,f,b}'; }
(/tmp/fw/udpb 192.168.77.109 8 &); sleep 1; r 10181720 8 >/dev/null
for i in 1 2 3 4 5 6; do a=$(head -1 /proc/stat); x=$(st); sleep 1; b=$(head -1 /proc/stat); y=$(st)
echo "$a $b" | awk '{n=NF/2;s=0;for(i=2;i<=n;i++){d[i]=$(i+n)-$i;s+=d[i]} printf "idle %d%% | ",100*d[5]/s}'
echo "$x $y" | awk '{printf "%d packets/s = %.1f Mbit/s, retries %d, lost %d, %s | ",$5-$1,($5-$1-$7+$3)*1472*8/1e6,$6-$2,$7-$3,$8}'
r 10181720 8 | awk '{for(i=1;i<=8;i++){printf "%d %d ",$i%65536,$i/65536} print ""}'; done
awk 'NR>1&&$3>0' /sys/kernel/debug/ieee80211/$P/netdev:$D/stations/$S/aqm; cat /sys/kernel/debug/ieee80211/$P/netdev:$D/stations/$S/airtime
