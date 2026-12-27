# connect_n.sh CHANNEL BW N : connect N times and show the negotiated width
cd "$(dirname "$0")/.."; . bench/fw.sh; [ "$1" != - ] && chan own $1 $2
for n in $(seq $3); do netsh wlan disconnect interface=WiFi >/dev/null; sleep 2; con; sleep 1
echo 'D=$(iw dev | awk "/Interface/{i=\$2} /OPEN/{print i}"); P=$(cat /sys/class/net/$D/phy80211/name); S=02:00:00:00:00:11; echo "$(cat /sys/kernel/debug/ieee80211/$P/netdev:$D/stations/$S/ht_capa | sed -n "2,4p" | tr "\n\t" "  ") $(cat /sys/kernel/debug/ieee80211/$P/netdev:$D/stations/$S/rc_stats | grep -c "^HT40")"' | timeout 8 bash router.sh; done
