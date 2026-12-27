# channel.sh CHANNEL HTMODE [noscan] : change 2.4 GHz (uci in RAM only), connect, measure twice
cd "$(dirname "$0")/.."
echo "uci set wireless.radio1.channel=$1; uci set wireless.radio1.htmode=$2; uci set wireless.radio1.noscan=${3:-0}; (wifi reload >/dev/null 2>&1 &); sleep 5; for i in \$(seq 1 25); do sleep 1; iw dev | grep -q OPEN && ip -4 addr | grep -q 77.1/ && break; done; iw dev phy1-ap1 info | grep channel" | timeout 40 bash router.sh
powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tr -d '\r' | tail -1
for i in 1 2; do python speed.py 192.168.77.109 6 both 2>&1 | tail -2 | tr -s '\r\n ' ' '; echo; done
echo 'iw dev phy1-ap1 station dump | grep -E "failed|bitrate"; dmesg | grep -ciE "warn|oops|does not answer|error"' | timeout 10 bash router.sh
