# single.sh CHANNEL MS LOADSEC [dBm] : single packets with time and level
cd "$(dirname "$0")/.."
[ -n "$4" ] && { echo "D=\$(iw dev | awk '/Interface/{i=\$2} /OPEN/{print i}'); iw dev \$D set txpower fixed ${4}00" | timeout 8 bash router.sh; }
(timeout 60 ssh -o ConnectTimeout=6 -o BatchMode=yes pi@esp-host "cd /tmp/n65u; python3 espcmd.py /dev/ttyACM0 45 'L $1 $2 02:00:00:00:00:B1 02:00:00:00:00:11'" > bench/einzel.txt 2>/dev/null) & sleep 2; python speed.py 192.168.77.109 $3 down; wait
