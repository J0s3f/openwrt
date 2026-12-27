# two_ears.sh NAME SEC SIZE KBIT PROG [IDX]: load; laptop (packets@level/receive rate) and ESP32 (AP beacons/data) side by side
cd "$(dirname "$0")/.."; ~/.platformio/penv/Scripts/python.exe load/esp.py 1 $(($2 + 34)) ${AP:-02:00:00:00:00:b0} 02:00:00:00:00:11 > load/bd-$1.esp &
bash load/count.sh "$@"; wait; echo "ESP32:"; tr -d '\r' < load/bd-$1.esp | awk '{printf "%s:%s/%s ",$3,$4,$5} END{print ""}'
