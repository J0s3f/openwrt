# v24.sh "VARIANTS" CHANNEL BW FILE [N] : compare variants at 2.4 GHz (throughput + CPU)
cd "$(dirname "$0")/.."; . bench/fw.sh; export ATLEAST=6
echo "uci set wireless.wtest5.disabled=1; uci set wireless.wtest5.ssid=N65U-OWE-Five; uci set wireless.wtest5.encryption=owe; uci -q delete wireless.wtest.disabled; uci set wireless.wtest.ssid=N65U-OPEN-Test; uci set wireless.wtest.encryption=none" | timeout 8 bash router.sh
for v in $1; do bash bench/load_stage.sh $v $2 $3 >/dev/null 2>&1; echo 'pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con; is_fw own || { echo "$v not connected" >> $4; continue; }; sleep 15
echo "== $(date +%T) $v $2 $3 $(timeout 15 python -P bench/delay.py 3 | grep -oE 'there median [0-9.]+')" >> $4; bash bench/load.sh down ${5:-5} 4 >> $4; bash bench/load.sh up 2 4 >> $4; done; echo END >> $4
