# owe40.sh "ORDER" : open and OWE at 40 MHz on channel 3 in turns, throughput + free CPU, and a profile
cd "$(dirname "$0")/.."; . bench/fw.sh
for m in $1; do
 if [ $m = owe ]; then S=N65U-OWE-Test; E=owe; else S=N65U-OPEN-Test; E=none; fi
 echo "uci set wireless.radio1.channel=3; uci set wireless.radio1.htmode=HT40; uci set wireless.radio1.noscan=1; uci set wireless.wtest.ssid=$S; uci set wireless.wtest.encryption=$E; (wifi reload >/dev/null 2>&1 &); sleep 18; iw dev | grep -A6 $S | grep channel" | timeout 45 bash router.sh
 if [ $m = owe ]; then powershell.exe -NoProfile -ExecutionPolicy Bypass -File wcon.ps1; else con; fi
 echo 'pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh
 bash bench/crypto.sh "$m HT40" 3
 timeout 60 bash bench/prof3.sh down > bench/prof40-$m.txt 2>&1; head -2 bench/prof40-$m.txt; grep -- '-- Module' bench/prof40-$m.txt
done
