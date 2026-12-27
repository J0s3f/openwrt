# saetest.sh : WPA3-SAE, mixed mode and WPA2 on both bands with the client
cd "$(dirname "$0")/.."; . bench/fw.sh
mode_() { echo "for s in wtest wtest5; do uci set wireless.\$s.encryption=$1; done; (wifi reload >/dev/null 2>&1 &); sleep 18; iw dev | grep -c 'ssid N65U-T'; pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)" | timeout 40 bash router.sh; }
run_() { # MODE SSID PROFILE
 local ip="" ; netsh wlan disconnect interface=WiFi >/dev/null; sleep 2
 for t in 1 2 3; do netsh wlan connect name=$2-$3 ssid=$2 interface=WiFi >/dev/null; for i in $(seq 12); do sleep 1; ip=$(ipconfig | iconv -c -t ascii | grep -oE '192\.168\.77\.[0-9]+' | grep -v '\.1$' | head -1); [ -n "$ip" ] && break; done; [ -n "$ip" ] && break; done
 [ -n "$ip" ] || { echo "$1 $2 $3: NO CONNECTION ($(netsh wlan show interfaces | iconv -c -t ascii | grep -E '^ +Status' | cut -d: -f2))"; return; }
 sleep 3; a=$(netsh wlan show interfaces | iconv -c -t ascii | grep -iE 'Authenti|Verschl|Cipher|Funktyp|Radio type|Kanal |Channel ' | cut -d: -f2 | tr -s ' \r\n' ' ')
 d=$(timeout 25 python -P speed.py $ip 6 down 2>&1 | grep -oE '[0-9.]+ Mbit' ); u=$(timeout 25 python -P speed.py $ip 6 up 2>&1 | grep -oE '[0-9.]+ Mbit')
 m=$(echo "for d in \$(iw dev | awk '/Interface/{print \$2}'); do iw dev \$d station dump | awk '/Station/{s=1}/MFP/{print \$2}'; done" | timeout 10 bash router.sh | tr '\n' ' ')
 echo "$1 $2 $3: $a | down $d up $u | MFP $m"; }
helpers
for m in sae sae-mixed psk2; do mode_ $m >/dev/null; for b in N65U-T2 N65U-T5; do [ $m != psk2 ] && run_ $m $b WPA3SAE; [ $m != sae ] && run_ $m $b WPA2PSK; done; done
