# mon-mesh.sh : monitor, ad-hoc and mesh interface once each, then the normal network again
cd "$(dirname "$0")/.."; cat <<'X' | timeout 55 bash router.sh
PH=$(ls -d /sys/class/ieee80211/* | while read p; do readlink $p/device | grep -q wmac || basename $p; done)
wifi down radio1; sleep 2; dmesg -c >/dev/null
echo "== Monitor"; iw phy $PH interface add mon0 type monitor; ip link set mon0 up; iw dev mon0 set channel 6; timeout 5 tcpdump -ni mon0 -w /tmp/m.pcap 2>&1 | grep captured; tcpdump -nr /tmp/m.pcap 2>/dev/null | grep -c Beacon; ip link set mon0 down; iw dev mon0 del; rm -f /tmp/m.pcap
echo "== Mesh"; iw list | grep -c 'mesh point'; iw phy $PH interface add mesh0 type mp 2>&1; iw dev mesh0 set channel 6 2>&1; ip link set mesh0 up && iw dev mesh0 mesh join n65u-mesh freq 2437 HT20 2>&1; sleep 2; iw dev mesh0 info | grep -E 'type|channel'; sleep 6; iw dev mesh0 mesh leave; ip link set mesh0 down; iw dev mesh0 del
echo "== Ad-hoc"; iw phy $PH interface add ibss0 type ibss 2>&1; ip link set ibss0 up; iw dev ibss0 ibss join n65u-adhoc 2437 HT20 2>&1; sleep 3; iw dev ibss0 link | head -2; iw dev ibss0 ibss leave; ip link set ibss0 down; iw dev ibss0 del
dmesg | grep -vE 'br-lan' | tail -6; (wifi up radio1 >/dev/null 2>&1 &) ; sleep 14; iw dev | grep ssid
X
