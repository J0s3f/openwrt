# capture_up.sh CHANNEL MS FILE : like capture_down.sh, but during on upload
cd "$(dirname "$0")/.."
(timeout 60 ssh -o ConnectTimeout=6 -o BatchMode=yes pi@esp-host "cd /tmp/n65u; python3 espcmd.py /dev/ttyACM0 40 'L $1 $2 02:00:00:00:00:B1 02:00:00:00:00:11'" > $3 2>/dev/null) &
timeout 25 python -P speed.py 192.168.77.109 $(($2/1000+4)) up; wait
