# sae1.sh MODE BAND(2|5) PROFILE : exactly one test network is on, connect, measure, log
cd "$(dirname "$0")/.."; . bench/fw.sh; M=$1 N=N65U-T$2 A=$3; [ $2 = 2 ] && { on=wtest; off=wtest5; } || { on=wtest5; off=wtest; }
echo "uci set wireless.$on.encryption=$M; uci set wireless.$on.disabled=0; uci set wireless.$off.disabled=1; (wifi reload >/dev/null 2>&1 &); for i in \$(seq 30); do sleep 1; iw dev | grep -q 'ssid $N' && ip -4 addr | grep -q 77.1/ && break; done; sleep 2; pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)" | timeout 45 bash router.sh
netsh wlan disconnect interface=WiFi >/dev/null; sleep 3; ip=
for t in 1 2 3 4; do netsh wlan show networks mode=bssid | iconv -c -t ascii | grep -q "$N" || { powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/ies.ps1 $N >/dev/null 2>&1; }; e=$(netsh wlan connect name=$N-$A ssid=$N interface=WiFi | iconv -c -t ascii | tr -d '\r\n'); for i in $(seq 14); do sleep 1; ip=$(ipconfig | iconv -c -t ascii | grep -oE '192\.168\.77\.[0-9]+' | grep -v '\.1$' | head -1); [ -n "$ip" ] && break; done; [ -n "$ip" ] && break; done
[ -n "$ip" ] || { echo "$M $N $A: NO CONNECTION [$e]"; echo 'logread | grep -iE "hostapd.*(STA|AP-STA|sae|EAPOL|auth)" | grep -v "psk=" | tail -8 | cut -c12-170' | timeout 10 bash router.sh; exit 1; }
sleep 3; a=$(netsh wlan show interfaces | iconv -c -t ascii | grep -iE 'Authenti|Verschl|Cipher|Funktyp|Radio type|Kanal |Channel ' | cut -d: -f2 | tr -s ' \r\n' ' ')
d=$(timeout 25 python -P speed.py $ip 6 down 2>&1 | grep -oE '[0-9.]+ Mbit' ); u=$(timeout 25 python -P speed.py $ip 6 up 2>&1 | grep -oE '[0-9.]+ Mbit')
f=$(echo "for d in \$(iw dev | awk '/Interface/{print \$2}'); do iw dev \$d station dump | awk '/MFP/{print \$2}'; done" | timeout 10 bash router.sh | tr '\n' ' ')
echo "$M $N $A (try $t): $a | down $d up $u | MFP $f"
