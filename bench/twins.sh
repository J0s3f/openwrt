# twins.sh SEC "pattern of variants" : count for 1 s after each calibration (x = none)
. bench/sets.sh; S=$1; P=$2
A=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tail -1)
cat > bench/z.sh <<X
W=\$(iw dev | awk '/Interface/{i=\$2} /OPEN/{print i}'); st() { iw dev \$W station dump | awk '/tx packets/{p=\$3} /tx retries/{r=\$3} /tx failed/{f=\$3} /signal:/{s=\$2} END{print p+0,r+0,f+0,s}'; }
E=\$((\$(cut -d. -f1 /proc/uptime)+$S)); sleep 3
while [ \$(cut -d. -f1 /proc/uptime) -lt \$E ]; do for v in $P; do [ \$v = x ] || echo vco\$v > /proc/inicmeas; a=\$(st); sleep 1; echo "\$v \$a \$(st)"; done; done
X
timeout $((S+18)) bash router.sh < bench/z.sh > bench/z.out 2>&1 & K=$(timeout $((S+12)) python bench/curve.py $IP $((S+4)) 2>&1 | tail -1); wait; echo "$K"
python - <<'P'
import collections
d=collections.defaultdict(list)
for l in open('bench/z.out'):
    x=l.split()
    if len(x)<9: continue
    p,r,f=[int(x[5+i])-int(x[1+i]) for i in range(3)]; d[x[0]].append((p,r*100//max(1,p),f))
for v,t in sorted(d.items()):
    n=len(t); s=sorted(a[0] for a in t); print('variant %s: n=%d frames/s mean %d median %d | bad(<1500) %d | lost %d in %d cases | %s'%(v,n,sum(s)/n,s[n//2],sum(a<1500 for a in s),sum(a[2] for a in t),sum(a[2]>0 for a in t),' '.join('%d'%(a[0]/100) for a in t)))
P
