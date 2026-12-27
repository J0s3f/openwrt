# hold.sh: keeps the laptop in the test network while the radio goes down and up, until bench/hold.stop exists
cd "$(dirname "$0")/.."; rm -f bench/hold.stop
while [ ! -e bench/hold.stop ]; do
 netsh.exe wlan show interfaces | grep -q "N65U-OPEN-Test" || { netsh.exe wlan connect name=N65U-OPEN-Test ssid=N65U-OPEN-Test interface=WiFi >/dev/null 2>&1; echo "$(date +%T) connect"; }
 sleep 3
done
