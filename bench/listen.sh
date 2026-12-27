# listen.sh CHANNEL "command" : ESP32 listens for 40 s, the router writes counters, with load
cd "$(dirname "$0")/.."
(timeout 90 ssh -o ConnectTimeout=6 -o BatchMode=yes pi@esp-host "cd /tmp/n65u; python3 espcmd.py /dev/ttyACM0 60 'S $1 36 02:00:00:00:00:B1 02:00:00:00:00:11'" > bench/listen.txt 2>/dev/null) &
(sed 's/${N:-9}/36/; s/^a=\$(z)/date +%s; a=$(z)/' bench/seconds.sh | timeout 60 bash router.sh > bench/b.out 2>&1) &
sleep 5; for i in 1 2 3; do $2; done; wait
