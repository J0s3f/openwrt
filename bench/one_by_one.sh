#!/bin/bash
# one_by_one.sh NAME STEP "mark|values" ... : beacon level for each setting at rest, back to the base value after each
. bench/sets.sh; N=$1; S=$2; shift 2; H="ssh -o BatchMode=yes -o ConnectTimeout=6 pi@esp-host"
cat radio/listen.py | $H 'cat > /tmp/listen.py; date +%s.%N' 2>/dev/null
for p in ttyACM0 ttyUSB0; do timeout 85 $H "timeout 80 python3 /tmp/listen.py /dev/$p 1 02:00:00:00:00:11" 2>/dev/null > bench/reg/e-$N-$p.txt & done
{ sed -n "/^lib='/,/^'/p" radio/ab.sh | sed "s/^lib='//; s/^'\$//"; echo "sleep 3"; for v in "$@"; do echo "do1 ${v#*|}; sleep 0; read u x < /proc/uptime; echo \"$(echo "${v%%|*}") \$(date +%s)\"; sleep $S"; done; } | timeout 75 bash router.sh > bench/reg/e-$N-marks.txt
wait; $H 'rm -f /tmp/listen.py' 2>/dev/null
python - $N $S <<'P'
import sys
n,S=sys.argv[1],int(sys.argv[2]); M=[l.rsplit(' ',1) for l in open('bench/reg/e-%s-marks.txt'%n) if l.strip()]
D={p:{int(l.split()[0]):int(l.split()[1]) for l in open('bench/reg/e-%s-%s.txt'%(n,p)) if len(l.split())==4} for p in ('ttyACM0','ttyUSB0')}
for m,t in M:
    t=int(t); print('%-22s'%m,'  '.join('%s %s'%(p[3:],' '.join(str(D[p].get(x,'-')) for x in range(t+1,t+S))) for p in D))
P
