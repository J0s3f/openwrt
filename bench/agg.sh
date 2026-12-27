# runs on the router for T seconds: aggregates, rates and retries of the client
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); P=$(cat /sys/class/net/$D/phy80211/name)
if [ -n "$MON" ]; then iw phy $P interface add mon0 type monitor; ip link set mon0 up; (timeout $((T+1)) tcpdump -xx -s 120 -lni mon0 'wlan[0]=0xd0' > /tmp/mon.txt 2>&1 &); fi
i=0; while [ $i -lt $T ]; do for s in /sys/kernel/debug/ieee80211/$P/netdev:$D/stations/*; do echo "$i $(awk '$1=="00"{print "RX="$2" TX="$5}' $s/agg_status) $(iw dev $D station dump | awk '/tx bitrate/{t=$3} /rx bitrate/{r=$3} /tx retries/{w=$3} /tx failed/{f=$3} /signal:/{s=$2} END{print "rates",t,r,"retries",w,"failed",f,"sig",s}')"; done; i=$((i+1)); sleep 1; done
[ -n "$MON" ] && { sleep 1; iw dev mon0 del; head -c 6000 /tmp/mon.txt; }
