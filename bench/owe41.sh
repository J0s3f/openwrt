# owe41.sh "ORDER" CHANNEL BW : open/owe in turns, download, upload, CPU, interrupts/s
cd "$(dirname "$0")/.."; . bench/fw.sh
for m in $1; do
 if [ $m = owe ]; then S=N65U-OWE-Test; E=owe; else S=N65U-OPEN-Test; E=none; fi
 echo "uci set wireless.radio1.channel=$2; uci set wireless.radio1.htmode=HT$3; uci set wireless.radio1.noscan=1; uci set wireless.wtest.ssid=$S; uci set wireless.wtest.encryption=$E; (wifi reload >/dev/null 2>&1 &); sleep 16; pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)" | timeout 45 bash router.sh
 if [ $m = owe ]; then powershell.exe -NoProfile -ExecutionPolicy Bypass -File wcon.ps1 >/dev/null; else con; fi
 echo "== $(date +%T) $m channel $2 HT$3 $(timeout 15 python -P bench/delay.py 3 | grep -oE 'there median [0-9.]+')"
 bash bench/load.sh down 2; bash bench/load.sh up 1; echo "a=\$(awk '/10100000.eth/{print \$2}' /proc/interrupts); sleep 4; b=\$(awk '/10100000.eth/{print \$2}' /proc/interrupts); echo \"irq/s \$(((b-a)/4))\"" > bench/irq.sh; (timeout 25 python -P speed.py 192.168.77.109 11 down &); sleep 2; timeout 20 bash router.sh < bench/irq.sh; sleep 7
done
