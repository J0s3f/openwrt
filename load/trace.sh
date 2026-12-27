# trace.sh NAME BIN SEC SIZE KBIT IDX POWER : restarts the chip (empty log), one load, fetches the log, compares
cd "$(dirname "$0")/.."; . bench/fw.sh
bash load/load_fw.sh load/$2.bin | tail -1
{ echo "set -- $3 $4 $5 $7; w=\$(iw dev | awk '/Interface/{i=\$2} /OPEN/{print i}' | head -1); echo $6 > /sys/kernel/debug/ieee80211/\${w%-*}/rc/fixed_rate_idx"; cat load/load_r.sh; echo "echo 4294967295 > /sys/kernel/debug/ieee80211/\${w%-*}/rc/fixed_rate_idx; iw dev \$w set txpower auto"; } | timeout 60 bash router.sh
bash load/fetch_log.sh load/$1.log; python load/check1.py load/$1.log
