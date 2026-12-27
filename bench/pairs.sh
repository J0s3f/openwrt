# pairs.sh "CHANNELS" BW "ORDER" FILE : both firmwares in turns, per block 4x download, 2x upload, 2x forwarded (down)
cd "$(dirname "$0")/.."; . bench/fw.sh; B=$2; Z=${START:-}
m() { timeout 25 python $* 2>/dev/null | tr -dc '0-9.'; }
for f in $3; do [ $f != "$Z" ] && { $f $B >/dev/null 2>&1; echo 'swconfig dev switch0 set max_length 2' | timeout 8 bash router.sh; timeout 10 bash router.sh < bench/nat.sh >/dev/null; Z=$f; }
for c in $1; do chan $f $c $B; echo 'pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con || con; for w in 1 2 3 4 5; do ping -n 8 -w 300 -S 192.168.77.109 192.168.77.1 >/dev/null; [ $B = 20 ] && break; x=$(netsh wlan show interfaces | iconv -c -t ascii | grep -oE 'MBit/s\) +: [0-9.]+' | awk '{print int($3)}' | sort -n | tail -1); [ "${x:-0}" -gt 150 ] && break; netsh wlan disconnect interface=WiFi >/dev/null; sleep 2; con; done; sleep 4; timeout 10 bash router.sh < bench/nat.sh >/dev/null
o=""; for i in 1 2 3 4; do o="$o $(m speed.py 192.168.77.109 7 down)"; done; o="$o |"; for i in 1 2; do o="$o $(m speed.py 192.168.77.109 5 up)"; done; o="$o |"; for i in 1 2; do o="$o $(m bench/forward.py 7 down)"; done
r=$(netsh wlan show interfaces | iconv -c -t ascii | grep -oE '(MBit/s|Mbps)\) +: [0-9.]+' | awk '{printf "%d ",$3}'); echo "$(date +%T) P $f $c $B |$o | $r" >> $4; done; done; echo END >> $4
