# rate_change.sh SEC SIZE KBIT: overflows at a high rate, then slow frames behind them: the fixed rate changes every second
now() { read a b < /proc/uptime; echo ${a%.*}${a#*.}; }; wait() { e=$(($(now) + $1)); while [ $(now) -lt $e ]; do :; done; }
w=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}' | head -1); F=/sys/kernel/debug/ieee80211/${w%-*}/rc/fixed_rate_idx
lsmod | grep -q fwstat || { insmod /tmp/fwstat.ko ver=1 words=20; sleep 2; cat /proc/fwstat > /dev/null; }; A=$(cat /proc/fwstat); a=$(cut -d, -f10,11 /sys/module/rt2800eth/parameters/own); /tmp/fw/udpq 192.168.77.109 $1 $2 $3 > /tmp/udp.out 2>&1 &
i=0; while [ $i -lt $1 ]; do echo 4294967295 > $F; sleep 1; echo 257 > $F; wait 40; i=$((i+1)); done; echo 4294967295 > $F; sleep 3
echo "$A|$(cat /proc/fwstat)" | awk -F'|' '{n=split($1,a," ");split($2,b," ");split("TX RX TXDROP RXDROP RXBAD PARTIAL STATUS MAXLOOP STAFULL RXSHORT STALOST STALATE NOMATCH OLD PAUSE PAUSEMAX PROOF VALUES HWOK HWFAIL",k," ");for(i=1;i<=n;i++)printf "%s=%d ",k[i],(i==8||i==16)?b[i]/200:b[i]-a[i];print ""}'
echo "own $a -> $(cut -d, -f10,11 /sys/module/rt2800eth/parameters/own)"; iw dev $w station dump | grep -E "inactive|tx failed"; ping -c 3 -q 192.168.77.109 | tail -2
