# owe7.sh open|owe : switch the test network, connect, measure twice, radio counters
cd "$(dirname "$0")/.."; . bench/fw.sh; [ $1 = owe ] && { N=N65U-OWE-Test; E=owe; } || { N=N65U-OPEN-Test; E=none; }
echo "uci set wireless.wtest.ssid=$N; uci set wireless.wtest.encryption=$E; (wifi reload >/dev/null 2>&1 &); sleep 14; pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)" | timeout 40 bash router.sh
netsh wlan disconnect interface=WiFi >/dev/null; sleep 3
for t in 1 2 3 4; do netsh wlan connect name=$N ssid=$N interface=WiFi >/dev/null; for i in $(seq 14); do sleep 1; ipconfig | grep -q '192\.168\.77\.109' && break 2; done; done
sleep 4; Z() { echo 'for d in $(iw dev | awk "/Interface/{print \$2}"); do iw dev $d station dump | awk "/tx packets|tx retries|tx failed|rx drop|rx packets/{printf \"%s \",\$NF} /signal avg|tx bitrate|rx bitrate/{printf \"%s \",\$3}"; done; iw dev $(iw dev | awk "/OPEN|OWE/{print i}/Interface/{i=\$2}" | head -1) survey dump | awk "/in use/{u=1}u&&/time/{printf \"%s \",\$(NF-1)}u&&/transmit/{exit}"; echo' | timeout 10 bash router.sh; }
Z; for i in 1 2; do echo "$1 $(timeout 25 python -P speed.py 192.168.77.109 5 down) | $(timeout 25 python -P speed.py 192.168.77.109 5 up)"; done; Z; ping -n 20 -w 500 192.168.77.1 | iconv -c -t ascii | tail -4 | tr '\n' ' '; echo
