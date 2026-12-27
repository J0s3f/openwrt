# r66.sh "CHANNELS" FILE N "VALUES" [BW] : own firmware, BBP R66 (hex) in fast turns; download, upload, delay
cd "$(dirname "$0")/.."; . bench/fw.sh; export ATLEAST=6; KA=$1; D=$2; N=$3; W=$4; B=${5:-40}
m() { timeout 25 python -P $* 2>/dev/null | tr -dc '0-9.'; }
w() { timeout 12 python -P bench/delay.py 2 2>/dev/null | grep -oE 'median [0-9.]+' | grep -oE '[0-9.]+' | tr '\n' ' '; }
s_() { echo "M=/proc/inicmeas; b() { echo \"w 1018101c \$1\" > \$M; cat \$M >/dev/null; }; b a1b00; b a42$1; b a1b20; b a42$1; b b4200; echo 'r 1018101c 1' > \$M; read a < \$M; printf '%x\n' \$((a & 255)); echo 'r 10181130 3' > \$M; cat \$M >/dev/null" | timeout 8 bash router.sh | tr -d '\n'; }
bel() { echo "echo 'r 10181138 1' > /proc/inicmeas; cat /proc/inicmeas; sleep 1; echo 'r 10181138 1' > /proc/inicmeas; cat /proc/inicmeas" | timeout 8 bash router.sh | tail -1 | awk '{printf "%.0f",$1/10000}'; }
for c in $KA; do chan own $c $B; echo 'pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con || con; sleep 12; is_fw own || continue
R=$W; for n in $(seq $N); do for v in $R; do r=$(s_ $v); set -- $(w); a=$1; z=$2; q=$(bel); d=$(m speed.py 192.168.77.109 6 down); u=$(m speed.py 192.168.77.109 4 up); echo "$(date +%T) r$v chan $c down ${d:--} up ${u:--} wait ${a:--} back ${z:--} second $q% now $r" >> $D; done; R="${R#* } ${R%% *}"; done; done; echo END >> $D
