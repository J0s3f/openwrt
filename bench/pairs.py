# pairs.py FILE... : RTS off/on in pairs (neighbouring measurements), mean, minimum and exact sign test
import sys,re,itertools
from collections import defaultdict
R=[]
for p in sys.argv[1:]:
    for z in open(p,encoding='utf-8'):
        m=re.match(r'\S+ (off|on) chan (\d+) down (\S+) up (\S+) wait (\S+)',z)
        if m: R.append((m[1],int(m[2]),*[float(x) if x!='-' else None for x in m.groups()[2:]]))
P=[(a,b) if a[0]=='off' else (b,a) for a,b in zip(R[::2],R[1::2]) if a[0]!=b[0] and None not in a+b]
def row(n,S):
    if not S: return
    out=[]
    for i,name in ((2,'down'),(3,'up'),(4,'wait')):
        x=[a[i] for a,b in S]; y=[b[i] for a,b in S]; d=[v-u for u,v in zip(x,y)]; t=abs(sum(d)); k=len(d)
        p=sum(abs(sum(s*abs(v) for s,v in zip(q,d)))>=t-1e-9 for q in itertools.product((1,-1),repeat=k))/2**k if k<=20 else float('nan')
        if k>20:
            import random; random.seed(1); p=sum(abs(sum(random.choice((1,-1))*abs(v) for v in d))>=t-1e-9 for _ in range(40000))/40000
        out.append(f"{name} {sum(x)/k:.1f}/{sum(y)/k:.1f} min {min(x)}/{min(y)} p={p:.3f}")
    print(n,'pairs',len(S),' | '.join(out))
for c in sorted({r[1] for r in R}): row(f'channel {c}',[q for q in P if q[0][1]==c])
row('all',P)
