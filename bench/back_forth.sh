# back_forth.sh CHANNEL N FILE : HT40, fast change between both firmwares; delay, 1x down, 1x up, delay
cd "$(dirname "$0")/.."; export ATLEAST=6; : "${NEWDRV:=bench/fin7}"; export NEWDRV; . bench/fw.sh; Z=${START:-}
s() { timeout 20 python -P speed.py 192.168.77.109 $1 $2 2>/dev/null | tr -dc '0-9.'; }; w() { timeout 15 python -P bench/delay.py 2 2>/dev/null | grep -oE 'there median [0-9.]+' | tr -dc '0-9.'; }
for i in $(seq $2); do for f in ${FOLGE:-vendor own}; do [ $f = "$Z" ] || { $f 40 >/dev/null 2>&1; Z=$f; }; chan $f $1 40
echo 'swconfig dev switch0 set max_length 2; pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con || con; sleep 5; is_fw $f || continue
a=$(w); d=$(s 4 down); u=$(s 4 up); [ $f = own ] && e=$({ echo "K=ext"; cat bench/ext.sh; } | timeout 15 bash router.sh | grep -oE '[0-9]+%' | tr '\n' ' ') || e=; echo "$(date +%T) $f $1 40 wait ${a:--} down ${d:-0} up ${u:-0} after $(w) $e" | tee -a $3; done; done
