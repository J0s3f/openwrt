# mtu.sh "ORDER" [CHANNEL BW] : load the driver with max_length 0 or 2, then CPU and throughput
cd "$(dirname "$0")/.."; . bench/fw.sh
for m in $1; do echo "swconfig dev switch0 set max_length $m; swconfig dev switch0 set apply" | timeout 8 bash router.sh
bash bench/load_driver.sh bench/fin2 > bench/load.out 2>&1; chan own ${2:-3} ${3:-40}; con; is_fw own || continue
echo "pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &); echo \"== max_length \$(swconfig dev switch0 get max_length) \$(dmesg | grep -c 'does not pass')\"" | timeout 8 bash router.sh
bash bench/load.sh down 2; bash bench/load.sh up 2; done
