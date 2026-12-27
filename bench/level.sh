# level.sh CHANNEL "dBm dBm ..." SEC : throughput and level at the ESP32 for each power setting
cd "$(dirname "$0")/.."; set -- "$1" "$2" "${3:-11}"
(timeout 100 ssh -o ConnectTimeout=6 -o BatchMode=yes pi@esp-host "cd /tmp/n65u; python3 espcmd.py /dev/ttyACM0 75 'S $1 58 02:00:00:00:00:B1 02:00:00:00:00:11'" > bench/listen.txt 2>/dev/null) & T0=$(date +%s%N); sleep 4
for p in $2; do echo "D=\$(iw dev | awk '/Interface/{i=\$2} /OPEN/{print i}'); iw dev \$D set txpower fixed ${p}00; iw dev \$D info | grep txpower" | timeout 8 bash router.sh | tr '\n' ' '; a=$(( ($(date +%s%N)-T0)/1000000000 )); o=$(python speed.py 192.168.77.109 $3 down); echo "$p dBm from second $a: $o"; sleep 1; done; wait; python bench/listen.py
