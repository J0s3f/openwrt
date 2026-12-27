# load_r_v.sh SEC SIZE KBIT [TXPOWER_mBm] : UDP in four categories, then the counters
w=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}' | head -1); [ -n "$4" ] && iw phy ${w%-*} set txpower fixed $4
lsmod | grep -q fwstat || insmod /tmp/fwstat.ko ver=1 words=21; for k in 1 2 3 4 5; do sleep 1; cat /proc/fwstat >/dev/null 2>&1 && break; done
A=$(cat /proc/fwstat); /tmp/fw/udpq 192.168.77.109 $1 $2 $3; sleep 1
echo "$A|$(cat /proc/fwstat)" | awk -F'|' '{n=split($1,a," ");split($2,b," ");split("TX RX TXDROP RXDROP RXBAD PARTIAL STATUS MAXLOOP STAFULL RXSHORT STALOST STALATE NOMATCH OLD PAUSE PAUSEMAX PROOF MISFIT VALUES HWOK HWFAIL",k," ");for(i=1;i<=n;i++)printf "%s=%d ",k[i],(i==8||i==16)?b[i]/200:b[i]-a[i];print ""}'
iw dev $w station dump | grep -E "tx failed|tx retries|tx bitrate|signal:"; iw dev $w info | grep txpower
