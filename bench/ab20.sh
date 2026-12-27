# ab20.sh CHANNEL N FILE [BW] : N times both firmwares one after the other, 4 uploads of 5 s each, delay before and after
cd "$(dirname "$0")/.."; export ATLEAST=6; : "${NEWDRV:=bench/fin7}"; export NEWDRV; . bench/fw.sh; B=${4:-20}; Z=${START:-}
w() { timeout 15 python -P bench/delay.py 2 2>/dev/null | grep -oE 'there median [0-9.]+' | tr -dc '0-9.'; }
for p in $(seq $2); do [ $((p%2)) = 1 ] && F="vendor own" || F="own vendor"; for f in $F; do [ $f = "$Z" ] || { $f $B >/dev/null 2>&1; Z=$f; }; chan $f $1 $B
echo 'swconfig dev switch0 set max_length 2; pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con || con; sleep 8; is_fw $f || continue; timeout 10 bash router.sh < bench/nat.sh >/dev/null
a=$(w); u=; for i in 1 2 3; do u="$u $(timeout 25 python -P speed.py 192.168.77.109 5 up | tr -dc '0-9.')"; done; v=; for i in 1 2; do v="$v $(timeout 25 python -P bench/forward.py 5 up | tr -dc '0-9.')"; done; [ $f = own ] && { (timeout 20 python -P speed.py 192.168.77.109 9 up >/dev/null &); sleep 1; z=$(timeout 20 bash router.sh < bench/rxerr.sh | head -1); } || z=
echo "$(date +%T) $f $1 $B wait $a up$u fwd$v after $(w) $z" | tee -a $3; done; done
