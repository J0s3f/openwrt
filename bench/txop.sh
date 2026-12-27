# txop.sh "CHANNELS" FILE N "VALUES" [BW] : own firmware, TXOP of BE (in 32 us) in fast turns; download, upload, delay
cd "$(dirname "$0")/.."; . bench/fw.sh; export ATLEAST=6; D=$2; N=$3; W=$4; B=${5:-40}
m() { timeout 25 python -P $* 2>/dev/null | tr -dc '0-9.'; }
w() { timeout 12 python -P bench/delay.py 2 2>/dev/null | grep -oE 'there median [0-9.]+' | tr -dc '0-9.'; }
s_() { echo "M=/proc/inicmeas; echo 'r 10181300 1' > \$M; read a < \$M; printf 'w 10181300 %x\n' \$(((a & ~255) | $1)) > \$M; cat \$M >/dev/null; echo 'r 10180220 1' > \$M; read b < \$M; printf 'w 10180220 %x\n' \$(((b & ~65535) | $1)) > \$M; cat \$M >/dev/null; echo 'r 10181300 1' > \$M; read a < \$M; echo \$((a & 255))" | timeout 8 bash router.sh; }
for c in $1; do chan own $c $B; echo 'pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con || con; sleep 12; is_fw own || continue
R=$W; for n in $(seq $N); do for v in $R; do r=$(s_ $v); a=$(w); d=$(m speed.py 192.168.77.109 6 down); u=$(m speed.py 192.168.77.109 4 up); echo "$(date +%T) t$v chan $c down ${d:--} up ${u:--} wait ${a:--} now $r" >> $D; done; R="${R#* } ${R%% *}"; done; done; echo END >> $D
