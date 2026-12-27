# runs on the router: the same with more counters
lsmod | grep -q fwstat || insmod /tmp/fwstat.ko ver=1 words=${N:-17}; for k in 1 2 3 4 5; do sleep 1; cat /proc/fwstat >/dev/null 2>&1 && break; done
s() { cat /proc/fwstat; }
diffr() { echo "$1|$2" | awk -F'|' '{n=split($1,a," ");split($2,b," ");split("TX RX TXDROP RXDROP RXBAD PARTIAL STATUS MAXLOOP STAFULL RXSHORT STALOST STALATE NOMATCH OLD PAUSE PAUSEMAX PROOF VALUES HWOK HWFAIL",k," ");for(i=1;i<=n;i++)printf "%s=%d ",k[i],(i==8||i==16)?b[i]/200:b[i]-a[i];print ""}'; }
for c in ${C:-60:2000 400:6000 1400:9000 1400:40000 90:9000}; do echo "udp 4 categories, size:kbit $c, ${T:-8} s"; A=$(s); /tmp/fw/udpq 192.168.77.109 ${T:-8} ${c%:*} ${c#*:}; sleep 1; diffr "$A" "$(s)"; done
