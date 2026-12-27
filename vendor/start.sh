# start.sh: vendor firmware in the chip (RAM only), the sequence that works; copies the helpers first
cd "$(dirname "$0")/.."; . bench/fw.sh; helpers
{ echo 'wifi down radio1; sleep 1; rmmod fwstat 2>/dev/null; rmmod rt2800eth; swconfig dev switch0 vlan 31 set ports "6t"; swconfig dev switch0 vlan 3 set ports "7 6t"; swconfig dev switch0 port 7 set pvid 3; swconfig dev switch0 set apply'; cat vendor/on.sh; } | timeout 90 bash router.sh | tail -2
timeout 15 bash router.sh < vendor/vlan.sh; sleep 12; ok; con; echo "laptop $I"; is_fw vendor && echo "vendor firmware confirmed by BSSID"
