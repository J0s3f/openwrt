# monitor.sh NAME IDX SEC SIZE KBIT [PROG]: slow load, and what the radio itself silent receives
cd "$(dirname "$0")/.."; . bench/fw.sh; con >/dev/null || con >/dev/null; sleep 2; powershell.exe -NoProfile -ExecutionPolicy Bypass -File load/lapt.ps1 -sec $(($3 + 14)) > load/monitor-$1.laptop.txt &
{ echo "set -- $2 $3 $4 $5 ${6:-udpq2}"; cat <<'X'
w=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}' | head -1); P=${w%-*}; F=/sys/kernel/debug/ieee80211/$P/rc/fixed_rate_idx
iw phy $P interface add mon2 type monitor flags control otherbss; ip link set mon2 up; M=$(iw dev $w station dump | awk '/^Station/{print $2;exit}')
dmesg -c >/dev/null; echo "T $(cut -d" " -f1 /proc/uptime)"; /tmp/fw/rxlisten mon2 $(($2 + 8)) $M & sleep 3; echo $1 > $F; /tmp/fw/$5 192.168.77.109 $2 $3 $4 >/dev/null 2>&1; echo 4294967295 > $F; wait; iw dev mon2 del
dmesg | grep CAL
X
} | timeout $(($3 + 60)) bash router.sh | tee load/monitor-$1.txt; wait; awk '{printf "%s %s %s | ",$2,$3,$5}' load/monitor-$1.laptop.txt | tr -d '\r' | sed 's/rssi=//g;s/on=True//g;s/on=False/off/g'; echo
