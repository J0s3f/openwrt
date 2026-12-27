# deaf.sh NAME ACTION WAIT
cd "$(dirname "$0")/.."; . bench/fw.sh; con >/dev/null || con >/dev/null; sleep 2; O=load/deaf-$1
~/.platformio/penv/Scripts/python.exe load/esp.py 1 $(($3 + 40)) 02:00:00:00:00:b0 02:00:00:00:00:11 > $O.esp & sleep 3
echo "sh /tmp/fw/deaf_r.sh $2 $3" | timeout $(($3 + 90)) bash router.sh | python -u load/ts.py RT > $O.rt; wait
echo "== $1"; python - $O <<'P'
import sys
e=[(float(a),b.split()) for a,_,b in (l.strip().split(' ',2) for l in open(sys.argv[1]+'.esp') if l.strip())]
r=[(float(a),b) for a,_,b in (l.rstrip().split(' ',2) for l in open(sys.argv[1]+'.rt') if len(l.split())>2)]
t0=[t for t,b in r if b.startswith('deaf')]; t0=t0[0] if t0 else r[0][0]
print('router:',' | '.join('%+.0f %s'%(t-t0,b.replace('neighbour-beacons','nb').replace(' txstatus','').replace('laptop','l')) for t,b in r if not b.startswith('[') )[:2600])
print('esp (s: AP beacons/data):',' '.join('%+.0f:%s/%s'%(t-t0,b[1],b[2]) for t,b in e))
P
