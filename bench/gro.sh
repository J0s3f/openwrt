# gro.sh up|down [N] : forwarded TCP stream; throughput, free CPU, bytes per forwarded packet (GRO)
cd "$(dirname "$0")/.."
for i in $(seq ${2:-2}); do
(sleep 4; timeout 40 python -P bench/forward.py 11 $1 > bench/gro.tmp 2>&1) &
cat <<'X' | timeout 40 bash router.sh
nft delete table inet wz 2>/dev/null; printf 'table inet wz {\n chain f {\n type filter hook forward priority -5; policy accept;\n ip saddr 192.168.77.109 counter\n ip daddr 192.168.77.109 counter\n }\n}\n' > /tmp/wz.nft; nft -f /tmp/wz.nft || exit 1
st(){ nft list table inet wz | awk '/counter/{printf "%s %s ", $6, $8}'; awk '/^cpu /{printf "%s %s %s ", $5, $8, $2+$3+$4+$5+$6+$7+$8}' /proc/stat; awk '/10100000.eth/{printf "%s ", $2}' /proc/interrupts; awk '/NET_RX/{printf "%s ", $2}' /proc/softirqs; cut -d' ' -f1 /proc/uptime; }
W1(){ while :; do a=$(cat /sys/class/net/eth0/statistics/rx_bytes); sleep 1; b=$(cat /sys/class/net/eth0/statistics/rx_bytes); [ $((b-a)) -gt 1200000 ] && break; done; sleep 1; }
W1; A=$(st); sleep 5; B=$(st); echo $A $B | awk '{t=$20-$10; dt=$17-$7; printf "from WLAN %d packets/s to %d bytes | to WLAN %d packets/s to %d bytes | free %d%% sirq %d%% irq/s %d net_rx/s %d\n", ($11-$1)/t, ($12-$2)/($11-$1+.01), ($13-$3)/t, ($14-$4)/($13-$3+.01), ($15-$5)*100/dt, ($16-$6)*100/dt, ($18-$8)/t, ($19-$9)/t}'
nft delete table inet wz; rm -f /tmp/wz.nft
X
wait; cat bench/gro.tmp; done
