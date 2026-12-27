# hears.sh down|up : what does the router hear during a transfer? free/busy per half, checksum and PLCP errors, false CCA
cd "$(dirname "$0")/.."
[ "$1" = nothing ] || (timeout 40 python -P speed.py 192.168.77.109 13 $1 > bench/idle.txt 2>&1 &); sleep 3
cat <<'X' | timeout 25 bash router.sh
M=/proc/inicmeas; r() { echo "r $1 1" > $M; awk '{print $NF}' $M | head -1; }
D=$(iw dev | awk '/Interface/{i=$2} /N65U-O/{print i}' | head -1); p() { iw dev $D station dump | awk '/rx packets/{print $3}'; }
f=0;b=0;s=0;e=0;h=0;c=0;l=0; for x in 10181130 10181134 10181138 10181700 10181704; do r $x >/dev/null; done; a=$(p)
for n in $(seq 1 30); do f=$((f+$(r 10181130))); b=$((b+$(r 10181134))); s=$((s+$(r 10181138))); v=$(r 10181700); w=$(r 10181704); e=$((e+(v&65535))); h=$((h+(v>>16))); c=$((c+(w&65535))); l=$((l+(w>>16))); true; done
T=$(((f+b)/1000)); echo "$T ms measured: free $((f/10/T))% busy $((b/10/T))% second half $((s/10/T))% | per s: frames $((($(p)-a)*1000/T)) CRC errors $((e*1000/T)) PHY errors $((h*1000/T)) false CCA $((c*1000/T)) PLCP errors $((l*1000/T))"
X
[ "$1" = nothing ] || { sleep 9; cat bench/idle.txt; }
