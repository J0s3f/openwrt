# time.sh : does throughput depend on the time since the start or on a new connection
IP=192.168.77.109; eval "$(sed -n "/^lib='/,/^run()/p" radio/ab.sh)"
m() { for i in $(seq ${2:-3}); do read a b c d <<<"$(run sta)"; R=$(timeout 20 python speed.py $IP 6 down 2>&1 | tail -1 | grep -oE '[0-9.]+ Mbit'); read e f g h <<<"$(run sta)"; echo "$(date +%T) $1: ${R:-stopped} Frames $((e-a)) retries $((f-b)) failed $((g-c)) Signal $h"; done; }
con() { netsh.exe wlan disconnect >/dev/null; sleep 3; IP=$(timeout 50 powershell.exe -NoProfile -ExecutionPolicy Bypass -File wcon.ps1 | tr -d '\r' | tail -1); }
m before; sleep 75; m "after a pause of 75 s"; con; m "after client connected again"
(echo 'P='; cat radio/loadfw.sh) | timeout 70 bash router.sh | tail -1; con; m "after radio restart"
con; m "new connection again" 3; echo END
