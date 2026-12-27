# bctest.sh NAME IFACE SEC SIZE KBIT: broadcast load, ESP32 listens (AP beacons, AP data, AP acks, laptop, others; count@dBm)
cd "$(dirname "$0")/.."; . bench/fw.sh; PY=~/.platformio/penv/Scripts/python.exe
$PY load/esp.py 1 $(($3 + 25)) 02:00:00:00:00:b0 02:00:00:00:00:11 > load/bc-$1.txt &
sleep 4; echo "I=$2; [ $2 = our ] && I=\$(iw dev | awk '/Interface/{i=\$2} /OPEN/{print i}' | head -1); /tmp/fw/bcast \$I $3 $4 $5" | timeout $(($3 + 20)) bash router.sh; wait
echo "== $1"; tr -d '\r' < load/bc-$1.txt | awk '{printf "%s:%s/%s/%s ",$1,$2,$3,$6} END{print ""}'
