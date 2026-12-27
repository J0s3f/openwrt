# wait.sh CHANNEL BW "ORDER" FILE : only delay without load and upload, many changes
cd "$(dirname "$0")/.."; . bench/fw.sh; Z=${START:-}
for f in $3; do [ "$f" != "$Z" ] && { $f $2 >/dev/null 2>&1; Z=$f; echo 'swconfig dev switch0 set max_length 2' | timeout 8 bash router.sh; }
chan $f $1 $2; echo 'pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con || con; sleep 6; is_fw $f || continue
o=""; for i in 1 2 3; do o="$o $(timeout 15 python -P bench/delay.py 5 | grep -oE 'there median [0-9.]+ 90% [0-9.]+' | awk '{print $3"/"$5}') $(timeout 15 python -P speed.py 192.168.77.109 4 up 2>/dev/null | tr -dc '0-9.')up"; done; echo "$(date +%T) $f $1 $2 $o" >> $4; done; echo END >> $4
