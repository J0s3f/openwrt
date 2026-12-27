# h40.sh CHANNEL BW : change the own firmware, connect the client, measure each direction with rates
cd "$(dirname "$0")/.."; . bench/fw.sh; chan own $1 $2; con || con || echo "no connection"; sleep 3
netsh wlan show interfaces | iconv -c -t ascii | grep -E 'Kanal|Channel|bertragungs|Transmit|Empfangs|Receive|Signal'
Z='D=$(iw dev | awk "/Interface/{i=\$2} /OPEN/{print i}"); iw dev $D info | grep channel; iw dev $D station dump | grep -E "signal:|bitrate|tx (packets|retries|failed)|rx (packets|drop)"'
echo "$Z" | timeout 10 bash router.sh
for d in up down up down; do python speed.py 192.168.77.109 6 $d 2>&1 | tail -1; done
echo "$Z" | timeout 10 bash router.sh
