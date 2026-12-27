# direct.sh "CHANNELS" N FILE : N rounds; both firmwares right after each other on each channel (HT40), in alternating order; delay, 2x down, 2x up, delay
cd "$(dirname "$0")/.."; : "${NEWDRV:?NEWDRV missing}"; . bench/fw.sh; export ATLEAST=6; D=$3
m() { timeout 25 python -P $* 2>/dev/null | tr -dc '0-9.'; }
w() { timeout 15 python -P bench/delay.py 3 2>/dev/null | grep -oE 'there median [0-9.]+' | tr -dc '0-9.'; }
ready() { local n=0 z; sleep 6; for z in $(seq 25); do ipconfig | grep -q '192\.168\.77\.109' && [ -n "$(timeout 8 python -P bench/delay.py 1 2>/dev/null)" ] && n=$((n+1)) || { n=0; con; }; [ $n -ge 2 ] && return; sleep 2; done; }
P=0; for dg in $(seq $2); do for c in $1; do P=$((P+1)); [ $((P%2)) = 1 ] && F="vendor own" || F="own vendor"; for f in $F; do
for v in 1 2; do $f 40 >/dev/null 2>&1; echo 'swconfig dev switch0 set max_length 2' | timeout 8 bash router.sh; chan $f $c 40; echo 'pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con || con; ready; is_fw $f && break; done
a=$(w); d1=$(m speed.py 192.168.77.109 6 down); u1=$(m speed.py 192.168.77.109 5 up); d2=$(m speed.py 192.168.77.109 6 down); u2=$(m speed.py 192.168.77.109 5 up); b=$(w)
echo "$(date +%T) $f $c 40 wait ${a:--} down ${d1:--} ${d2:--} up ${u1:--} ${u2:--} pair $P after ${b:--}" >> $D; done; done; done; echo END >> $D
