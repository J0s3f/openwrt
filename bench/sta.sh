# sta.sh CHANNEL BW : router as a client of the open hotspot of on ESP32-S3; throughput in both directions
cd "$(dirname "$0")/.."; P="ssh -b PC_ADDRESS -o BatchMode=yes -o ConnectTimeout=6 pi@esp-host"
(echo "A $1 $2"; sleep 20; echo Q; echo "T 8"; echo "P 8"; echo Q) | timeout 75 $P 'cd /tmp/n65u; python3 esprun.py /dev/ttyACM0 | grep -v "^#"' 2>/dev/null &
cat <<'X' | timeout 60 bash router.sh
wifi down radio1; sleep 2; dmesg -c >/dev/null; PH=$(ls -d /sys/class/ieee80211/* | while read p; do readlink $p/device | grep -q wmac || basename $p; done)
iw phy $PH interface add sta0 type managed; ip link set sta0 up; sleep 1
iw dev sta0 scan 2>/dev/null | grep -cE '^BSS' ; iw dev sta0 scan 2>/dev/null | grep -B12 'ESP-AP' | grep -E 'signal|SSID|freq'
iw dev sta0 connect N65U-ESP-AP; for i in 1 2 3 4 5 6 7 8; do sleep 1; iw dev sta0 link | grep -q Connected && break; done
ip addr add 192.168.77.1/24 dev sta0; iw dev sta0 link; ping -c 5 192.168.77.2 | tail -2
nft insert rule inet fw4 input iifname sta0 accept; sleep 34
iw dev sta0 station dump | grep -E 'failed|retries|tx packets|bitrate|signal:|beacon loss'; iw dev sta0 link | head -1
iw dev sta0 disconnect; ip link set sta0 down; iw dev sta0 del; nft -a list chain inet fw4 input | grep sta0 | sed 's/.*handle //' | while read h; do nft delete rule inet fw4 input handle $h; done
dmesg | grep -vE 'br-lan' | tail -8; (wifi up radio1 >/dev/null 2>&1 &)
X
wait
