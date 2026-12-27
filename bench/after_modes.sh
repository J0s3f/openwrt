# after_modes.sh : CPU load after each special mode (channel 3, HT20)
cd "$(dirname "$0")/.."; . bench/fw.sh
PRE='PH=$(ls -d /sys/class/ieee80211/* | while read p; do readlink $p/device | grep -q wmac || basename $p; done)'
up='(wifi up radio1 >/dev/null 2>&1 &); sleep 14; pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)'
m() { con; is_fw own; echo "== $1"; bash bench/load.sh down 2; bash bench/load.sh up 1; }
special() { printf '%s\n' "$PRE" "wifi down radio1; sleep 2" "$1" "$up" | timeout 60 bash router.sh; }
[ "$1" ] || chan own 3 40
m "fresh"
special 'true' ; m "wifi down/up"
special 'iw phy $PH interface add mon0 type monitor; ip link set mon0 up; iw dev mon0 set channel 6; timeout 5 tcpdump -ni mon0 -w /tmp/m.pcap 2>/dev/null; rm /tmp/m.pcap; ip link set mon0 down; iw dev mon0 del'; m "after Monitor"
special 'iw phy $PH interface add ibss0 type ibss; ip link set ibss0 up; iw dev ibss0 ibss join n65u-adhoc 2437 HT20; sleep 8; iw dev ibss0 ibss leave; ip link set ibss0 down; iw dev ibss0 del'; m "after Ad-hoc"
special 'iw phy $PH interface add mesh0 type mp; ip link set mesh0 up; iw dev mesh0 mesh join n65u-mesh freq 2437 HT20; sleep 6; iw dev mesh0 mesh leave; ip link set mesh0 down; iw dev mesh0 del'; m "after Mesh"
