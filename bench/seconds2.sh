# seconds2.sh "CHANNEL:BW ..." : CCA (first/second half) once without and once with a connected client
cd "$(dirname "$0")/.."; . bench/fw.sh; export ATLEAST=6
mi() { cat <<'X' | timeout 25 bash router.sh
M=/proc/inicmeas; r() { echo "r $1 1" > $M; cat $M; }
D=$(iw dev | awk '/Interface/{i=$2} /N65U-O/{print i}' | head -1); p() { cat /sys/class/net/$D/statistics/tx_packets /sys/class/net/$D/statistics/rx_packets | tr '\n' ' '; }
r 10181130 | head -2 | tr '\n' ' '; r 10181134 >/dev/null; r 10181138 >/dev/null; a=$(p); o=""; for n in 1 2 3 4 5 6; do sleep 1; o="$o $(r 10181130 | awk '{print $NF}')/$(r 10181138 | awk '{print $NF}')"; done; echo "primary/second: $o  packets $a -> $(p)"
X
}
for k in $1; do c=${k%:*}; b=${k#*:}; netsh wlan disconnect interface=WiFi >/dev/null; chan own $c $b; echo "== $(date +%T) channel $c HT$b without client"; mi; con; is_fw own; echo "   with client"; mi; done
echo "r 1018110c 1" > /dev/null; echo 'for a in 1018110c 10181130 10181138; do echo "r $a 1" > /proc/inicmeas; cat /proc/inicmeas; done; ps w | grep udpt | head -3' | timeout 8 bash router.sh
