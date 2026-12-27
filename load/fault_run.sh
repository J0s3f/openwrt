# fault_run.sh BIN SEC SIZE KBIT IDX ROUNDS : counters with a test firmware
cd "$(dirname "$0")/.."; . bench/fw.sh; bash load/load_fw.sh load/$1.bin | tail -1
for r in $(seq $6); do { echo "set -- $2 $3 $4; w=\$(iw dev | awk '/Interface/{i=\$2} /OPEN/{print i}' | head -1); echo $5 > /sys/kernel/debug/ieee80211/\${w%-*}/rc/fixed_rate_idx"; cat load/load_r_v.sh; echo "echo 4294967295 > /sys/kernel/debug/ieee80211/\${w%-*}/rc/fixed_rate_idx; dmesg | tail -3 | grep -iE 'warn|error|stuck|restart|lost'"; } | timeout 90 bash router.sh; done
