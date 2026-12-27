# reconnect.sh N : connect again without a change of the radio and measure shortly
cd "$(dirname "$0")/.."; . bench/fw.sh
for n in $(seq $1); do netsh wlan disconnect interface=WiFi >/dev/null; sleep 2; con; sleep 1; echo "$(date +%T) $(python speed.py 192.168.77.109 4 down 2>/dev/null | tr -dc '0-9.') $(python speed.py 192.168.77.109 4 up 2>/dev/null | tr -dc '0-9.') $(netsh wlan show interfaces | iconv -c -t ascii | grep -oE '((MBit/s|Mbps)\) +|(Kanal|Channel) +|BSSID +): [0-9a-f.:]+' | awk '{print $NF}' | tr '\n' ' ')"; done
