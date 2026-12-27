# counters.sh : counters of driver, station and TCP on the router during an upload
(sleep 4; cat <<'X' | timeout 30 bash router.sh
W=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); D=/sys/module/rt2800eth/parameters/dbg
s() { echo "$(cat $D) sta $(iw dev $W station dump | awk '/rx packets/{print $3}') dup $(cat /sys/kernel/debug/ieee80211/phy*/netdev*$W/stations/*/num_duplicates 2>/dev/null) tcp $(awk '/^Tcp:/{getline;print $11}' /proc/net/snmp) $(awk '/^TcpExt/{if(!h){split($0,n);h=1}else{for(i=2;i<=NF;i++)if(n[i]~/OFOQueue|DSACKOldSent|TCPRcvCollapsed|RcvPruned|TCPOFODrop|TCPBacklogDrop/)printf "%s=%s ",n[i],$i}}' /proc/net/netstat)"; }
s; sleep 8; s; cat /proc/net/softnet_stat
X
) & timeout 40 python speed.py 192.168.77.109 16 up; wait
