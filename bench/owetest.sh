# owetest.sh RADIO NOHWCRYPT : OWE network on radio0 (5 GHz) or radio1 (2.4 GHz)
. bench/fw.sh; R=$1; N=$2
cat <<X | timeout 80 bash router.sh
wifi down; sleep 2; rmmod inicmeas 2>/dev/null; rmmod rt2800eth; rmmod rt2800soc; sleep 1; echo -n ' ' > /sys/module/firmware_class/parameters/path
dmesg -c >/dev/null; insmod /lib/modules/\$(uname -r)/rt2800soc.ko nohwcrypt=$N; insmod /lib/modules/\$(uname -r)/rt2800eth.ko nohwcrypt=$N
for i in \$(seq 30); do sleep 1; dmesg | grep -q "RF chipset 000c" && break; done
uci set wireless.wtest.ssid=N65U-OWE-Test; uci set wireless.wtest.encryption=owe; uci set wireless.wtest.device=$R; uci set wireless.radio1.channel=6; uci set wireless.radio1.htmode=HT20
(wifi up >/dev/null 2>&1 &); for i in \$(seq 40); do sleep 1; iw dev | grep -q OWE && ip -4 addr | grep -q 77.1/ && break; done; /etc/init.d/dnsmasq restart 2>/dev/null; /etc/init.d/firewall reload 2>/dev/null; pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)
echo "nohwcrypt soc=\$(cat /sys/module/rt2800soc/parameters/nohwcrypt) eth=\$(cat /sys/module/rt2800eth/parameters/nohwcrypt) MTU \$(cat /sys/class/net/eth0/mtu)"
X
netsh wlan add profile filename="$(cygpath -w bench/owe.xml)" interface=WiFi user=current >/dev/null; A=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_owe.ps1 | tr -d '\r' | tail -1); echo "laptop $A"
u=$(timeout 25 python speed.py 192.168.77.109 6 up | tr -dc '0-9.'); d=$(timeout 25 python speed.py 192.168.77.109 6 down | tr -dc '0-9.'); echo "$(date +%T) $R nohwcrypt=$N up $u down $d"; ping -n 10 -S 192.168.77.109 -l 1400 192.168.77.1 | grep -E "lost"
netsh wlan show interfaces | iconv -c -t ascii | grep -E "Authenti|Verschl|Cipher|Kanal|Channel|Funktyp|Radio type"
echo 'W=$(iw dev | awk "/Interface/{i=\$2} /OWE/{print i}"); iw dev $W station dump | grep -E "MFP|authorized|tx failed|tx packets|rx packets|rx drop"; dmesg | grep -iE "warn|bug|rt2800eth wifi:|mic" | tail -4' | timeout 12 bash router.sh | tr -s '\t ' ' ' | tr '\n' ';'; echo
