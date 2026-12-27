# reconnect_curve.sh CHANNEL BW N [SEC] : connect again and show the curve
cd "$(dirname "$0")/.."; . bench/fw.sh; [ "$1" != - ] && chan ${FW:-own} $1 $2
for n in $(seq $3); do netsh wlan disconnect interface=WiFi >/dev/null; sleep 2; con; [ $((n%2)) = 1 ] && r=up || r=down; timeout $(( ${4:-25}+20 )) python bench/per_second.py ${4:-25} $r 2>&1 | tail -1; netsh wlan show interfaces | iconv -c -t ascii | grep -oE '(MBit/s|Mbps)\) +: [0-9.]+' | awk '{printf "%s ", $3} END{print ""}'; done
