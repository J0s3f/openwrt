# curve40.sh CHANNEL BW "ORDER" FILE SEC : long download after a pause of 30 s, mean of each 5 s
cd "$(dirname "$0")/.."; . bench/fw.sh; Z=${START:-}
for f in $3; do [ $f != "$Z" ] && { $f $2 >/dev/null 2>&1; echo 'swconfig dev switch0 set max_length 2' | timeout 8 bash router.sh; Z=$f; }; chan $f $1 $2; echo 'pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con || con; sleep 30
echo "$(date +%T) $f $(python -P bench/per_second.py $5 down | cut -d' ' -f2- | awk '{for(i=1;i<=NF;i++){s+=$i; t+=$i; if(i%5==0){printf "%.0f ",s/5; s=0}} printf "| mean %.1f",t/NF}') $(netsh wlan show interfaces | iconv -c -t ascii | grep -oE '(MBit/s|Mbps)\) +: [0-9.]+' | awk '{printf "%d ",$3}')" >> $4; done; echo END >> $4
