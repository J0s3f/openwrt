# p3.sh "ORDER" : compare variants at 5 GHz (open), throughput + CPU
cd "$(dirname "$0")/.."; . bench/fw.sh
echo "uci set wireless.wtest.disabled=1; uci delete wireless.wtest5.disabled; uci set wireless.wtest5.ssid=N65U-OPEN-Test; uci set wireless.wtest5.encryption=none; uci show wireless.radio0 | grep -E 'htmode|channel'" | timeout 8 bash router.sh
for v in $1; do bash bench/load_driver.sh bench/$v > bench/load.out 2>&1
echo "sleep 3; swconfig dev switch0 set max_length 2; pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &); iw dev | grep -A6 OPEN | grep channel" | timeout 15 bash router.sh; con
echo "== $(date +%T) $v $(netsh wlan show interfaces | iconv -c -t ascii | grep -oE '((MBit/s|Mbps)\) +|(Kanal|Channel) +): [0-9.]+' | awk '{printf "%s ",$NF}')"; bash bench/load.sh down 2; bash bench/load.sh up 1; done
