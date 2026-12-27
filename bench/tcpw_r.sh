# runs on the router: state of TCP (port 5001) and queue of the station each round
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); P=$(cat /sys/class/net/$D/phy80211/name)
S=$(ls -d /sys/kernel/debug/ieee80211/$P/netdev:$D/stations/*/ | head -1); ls $S | tr '\n' ' '; echo; head -2 $S/aqm
i=0; while [ $i -lt 60 ]; do i=$((i+1)); read u x < /proc/uptime
echo "$u | $(awk '$2~/:1389$/ && $4=="01"{print "txq",$5,"tm",$6,"retr",$7,"rto",$13,"cwnd",$16,"ssth",$17}' /proc/net/tcp | tail -1) | $(awk '$1=="0"{print}' $S/aqm)"; usleep 400000 2>/dev/null || sleep 1; done
