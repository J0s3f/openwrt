# runs on the router: counters of the firmware during a load (kernel/fwstat)
lsmod | grep -q fwstat || insmod /tmp/fwstat.ko; sleep 1
s() { cat /proc/fwstat; }
d() { set -- $1 -- $2; a=""; i=0; for x in $1; do :; done; }
diffr() { echo "$1|$2" | awk -F'|' '{n=split($1,a," ");split($2,b," ");split("TX RX TXDROP RXDROP RXBAD PARTIAL STATUS MAXLOOP STAFULL RXSHORT STALOST STALATE",k," ");for(i=1;i<=n;i++)printf "%s=%d ",k[i],i==8?b[i]/200:b[i]-a[i];print ""}'; }
echo "idle 5 s"; A=$(s); sleep 5; diffr "$A" "$(s)"
for c in "60 2000" "400 6000" "1400 9000" "1400 40000"; do echo "udp 4 categories, size/kbit $c, 10 s"; A=$(s); /tmp/fw/udpq 192.168.77.109 10 $c; diffr "$A" "$(s)"; done
