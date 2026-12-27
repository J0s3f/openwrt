# delay_compare.sh "FW:BW ..." CHANNEL : delay in each direction for both firmwares and widths
cd "$(dirname "$0")/.."; . bench/fw.sh; Z=${START:-}
for x in $1; do f=${x%:*}; b=${x#*:}; [ "$f" != "$Z" ] && { $f $b >/dev/null 2>&1; Z=$f; }; chan $f $2 $b; echo 'pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con || con; sleep 8; is_fw $f || continue
echo "$(date +%T) $f $b MHz: $(timeout 30 python -P bench/delay.py 10 last | sed 's/max.*back/back/; s/ max.*//' | tr '\n' ' ') Rate $(netsh wlan show interfaces | iconv -c -t ascii | grep -oE '(MBit/s|Mbps)\) +: [0-9.]+' | awk '{printf "%d ",$3}')"; done
