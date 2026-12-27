# building blocks: vendor BW | own | chan FW CHANNEL BW | measure NAME CHANNEL BW [SEC]
. ./config.sh
con() { for k in 1 2 3; do I=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tr -d '\r' | tail -1); case $I in 192.168.77.*) return 0;; esac; done; return 1; }
ok() { for i in 1 2 3 4 5 6; do echo 'touch /tmp/vlan-ok; echo ok' | timeout 10 bash router.sh | grep -q ok && return; sleep 3; done; }
helpers() { { tar --mode=755 -C bin -cf - $(cd bin; ls | grep -v '\.ko$'); } | timeout 30 ssh -T $SSHO root@192.168.1.1 'mkdir -p /tmp/fw; tar -C /tmp/fw -xf -'; tar --mode=755 -C vendor -cf - profile.sh $(cd vendor; ls rt3352-inic.bin 2>/dev/null) | timeout 30 ssh -T $SSHO root@192.168.1.1 'tar -C /tmp/fw -xf -'; }
vendor() { [ "$1" = 40 ] && s=vendor/on40.sh || s=vendor/on.sh; timeout 60 bash router.sh < $s | tail -1; timeout 15 bash router.sh < vendor/vlan.sh; sleep 12; ok; }
own() { timeout 30 bash router.sh < vendor/vlan_undo.sh; sleep 13; ok; [ -n "$NEWDRV" ] && [ "$NEWDRV" != image ] && bash bench/load_driver.sh $NEWDRV | grep -c ssid; echo "(wifi up >/dev/null 2>&1 &); for i in \$(seq 25); do sleep 1; iw dev | grep -q OPEN && break; done; pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)" | timeout 10 bash router.sh; }
chan() { if [ $1 = vendor ]; then cat <<X | timeout 40 bash router.sh >/dev/null
cd /tmp/fw; killall inicd; sleep 1; [ $2 -le ${ATLEAST:-4} ] && x=1 || x=0; [ $3 = 40 ] && b=1 || b=0
sed -i "s/^Channel=.*/Channel=$2/; s/^HT_EXTCHA=.*/HT_EXTCHA=\$x/; s/^HT_BW=.*/HT_BW=\$b/; s/^HT_BSSCoexistence=.*/HT_BSSCoexistence=\$((1-b))/" profile
(./inicd -b eth0.1 -r eth0.1 -f rt3352-inic.bin -p profile -e eeprom -g /sys/class/gpio/gpio513/value > inicd.log 2>&1 </dev/null &)
for i in \$(seq 20); do sleep 1; grep -q 'is up' inicd.log && break; done
X
sleep 2
 else echo "uci set wireless.radio1.channel=$2; uci set wireless.radio1.htmode=HT$3; uci set wireless.radio1.noscan=1; (wifi reload >/dev/null 2>&1 &); sleep 3; for i in \$(seq 1 22); do sleep 1; ip -4 addr | grep -q 77.1/ && iw dev | grep -A6 OPEN | grep -q 'channel $2 ' && break; done" | timeout 35 bash router.sh; fi; }
measure() { con || { echo "$(date +%T) VALUE $1 $2 $3 up - down -"; return; }; s=${4:-5}; u=$(timeout 25 python speed.py 192.168.77.109 $s up 2>/dev/null | tr -dc '0-9.'); sleep 1; d=$(timeout 25 python speed.py 192.168.77.109 $s down 2>/dev/null | tr -dc '0-9.'); k=$(netsh wlan show interfaces | iconv -c -t ascii | grep -oE '(Kanal|Channel) +: [0-9]+' | grep -oE '[0-9]+$'); echo "$(date +%T) VALUE $1 $2 $3 up ${u:--} down ${d:--} clientchan $k"; }
# is_fw vendor|own : is the client connected to the expected firmware? (BSSID ...b0 = vendor, ...b1 = own)
is_fw() { local b=$(netsh wlan show interfaces | iconv -c -t ascii | grep -oE '02:00:00:00:00:b[01]'); case $1$b in vendor*b0|own*b1) return 0;; esac; echo "WRONG FIRMWARE: expected $1, BSSID $b" >&2; return 1; }
