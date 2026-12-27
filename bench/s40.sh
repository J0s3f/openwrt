# s40.sh BW "BLOCKS" "ORDER" FILE : both firmwares in blocks; per channel delay, 2x down, 2x up, forwarded down/up
cd "$(dirname "$0")/.."; : "${NEWDRV:?NEWDRV missing}"; . bench/fw.sh; B=$1; Z=${START:-}; k=0
ready() { local n=0 i; sleep 8; for i in $(seq 25); do ipconfig | grep -q '192\.168\.77\.109' && [ -n "$(timeout 8 python -P bench/delay.py 1 2>/dev/null)" ] && n=$((n+1)) || { n=0; con; }; [ $n -ge 2 ] && return; sleep 2; done; }
m() { timeout 25 python -P $* 2>/dev/null | tr -dc '0-9.'; }
for f in $3; do for bl in $2; do echo "$f $bl"; done; done > /dev/null
bi=0; for bl in $2; do bi=$((bi+1)); F=$3; [ $((bi%2)) = 0 ] && F=$(echo $3 | awk '{for(n=NF;n;n--)printf "%s ",$n}')
for f in $F; do [ "$f" != "$Z" ] && { $f $B >/dev/null 2>&1; Z=$f; echo 'swconfig dev switch0 set max_length 2' | timeout 8 bash router.sh; }
for c in ${bl//,/ }; do for v in 1 2; do chan $f $c $B; echo 'pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con || con; ready; is_fw $f && break; $f $B >/dev/null 2>&1; done
timeout 10 bash router.sh < bench/nat.sh >/dev/null
w=$(timeout 15 python -P bench/delay.py 3 | grep -oE 'there median [0-9.]+' | tr -dc '0-9.'); d1=$(m speed.py 192.168.77.109 6 down); u1=$(m speed.py 192.168.77.109 5 up); fd=; fu=; [ -n "$SHORT" ] || { fd=$(m bench/forward.py 6 down); fu=$(m bench/forward.py 5 up); }; d2=$(m speed.py 192.168.77.109 6 down); u2=$(m speed.py 192.168.77.109 5 up); w2=$(timeout 15 python -P bench/delay.py 3 2>/dev/null | grep -oE 'there median [0-9.]+' | tr -dc '0-9.')
echo "$(date +%T) $f $c $B wait ${w:--} down ${d1:--} ${d2:--} up ${u1:--} ${u2:--} fwd ${fd:--} ${fu:--} $(netsh wlan show interfaces | iconv -c -t ascii | grep -oE '((MBit/s|Mbps)\) +|(Kanal|Channel) +): [0-9.]+' | awk '{printf "%s ",$NF}') after ${w2:--}" >> $4; done; done; done; echo END >> $4
