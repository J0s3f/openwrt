# p3b.sh "ORDER" FILE : 5 downloads and 2 uploads per variant at 5 GHz, after 25 s at rest
cd "$(dirname "$0")/.."; . bench/fw.sh
echo "uci set wireless.wtest.disabled=1; uci -q delete wireless.wtest5.disabled; uci set wireless.wtest5.ssid=N65U-OPEN-Test; uci set wireless.wtest5.encryption=none" | timeout 8 bash router.sh
for v in $1; do bash bench/load_driver.sh bench/$v > bench/load.out 2>&1
echo "sleep 3; swconfig dev switch0 set max_length 2; pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)" | timeout 15 bash router.sh; con; sleep 25
echo "== $(date +%T) $v" >> $2; bash bench/load.sh down 5 4 >> $2; bash bench/load.sh up 2 4 >> $2; done; echo END >> $2
