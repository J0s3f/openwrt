# seconds.sh "CHANNELS" : how busy both halves of the channel are (CCA counters of the chip) and the delay of the client
cd "$(dirname "$0")/.."; . bench/fw.sh; export ATLEAST=6
for c in $1; do chan own $c 40; echo 'pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con; is_fw own || continue
for w in 40 ; do W=$(timeout 15 python -P bench/delay.py 3 | grep -oE 'there median [0-9.]+ 90% [0-9.]+')
cat <<'X' | timeout 20 bash router.sh
M=/proc/inicmeas; r() { echo "r $1 1" > $M; cat $M | tr -dc '0-9a-fx '; }
r 10181134 >/dev/null; r 10181130 >/dev/null; r 10181138 >/dev/null; b=0; s=0; i=0
for n in 1 2 3 4 5 6 7 8; do sleep 1; echo "idle $(r 10181134) busy $(r 10181130) second $(r 10181138)"; done | tail -4
X
echo "== $(date +%T) channel $c client $W"; done; done
