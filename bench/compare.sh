# compare.sh BW "BLOCKS" "ORDER" FILE : both firmwares per block of channels (comma), 4 directions of 6 s each
cd "$(dirname "$0")/.."; . bench/fw.sh; B=$1; Z=${START:-}
t1() { o=$(timeout 25 python $1 2>&1 | grep -oE '[0-9.]+ Mbit' | tr -dc '0-9.'); echo -n " ${o:--}"; sleep 0.5; }
F="$3"; for b in $2; do for f in $F; do
[ $f != "$Z" ] && { $f $B >/dev/null 2>&1; echo 'swconfig dev switch0 set max_length 2' | timeout 8 bash router.sh; timeout 10 bash router.sh < bench/nat.sh >/dev/null; Z=$f; }
for c in ${b//,/ }; do chan $f $c $B; echo 'pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; timeout 10 bash router.sh < bench/nat.sh >/dev/null; con || con || { echo "$(date +%T) W $f $c $B - - - -" >> $4; continue; }
sleep 5; timeout 10 bash router.sh < bench/nat.sh >/dev/null; echo "$(date +%T) W $f $c $B$(t1 'speed.py 192.168.77.109 6 up')$(t1 'speed.py 192.168.77.109 6 down')$(t1 'bench/forward.py 6 up')$(t1 'bench/forward.py 6 down') $(netsh wlan show interfaces | iconv -c -t ascii | grep -oE '(Kanal|Channel) +: [0-9]+' | grep -oE '[0-9]+$')" >> $4; done; done; F=$(echo $F | awk '{for(i=NF;i;i--)printf "%s ",$i}'); done; echo END >> $4
