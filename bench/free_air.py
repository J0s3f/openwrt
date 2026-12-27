# free_air.py FROM TO FILE... : only rounds with free air (client waits <20 ms before, and after if measured); permutation within the channels
import sys,re,random
from collections import defaultdict
lo,hi=int(sys.argv[1]),int(sys.argv[2]); R=[]
for p in sys.argv[3:]:
    for z in open(p,encoding='utf-8',errors='ignore'):
        m=re.match(r'\S+ (vendor|own) (\d+) \d+ wait (\S+) down (\S+) (\S+) up (\S+) (\S+) fwd (\S+) (\S+)(?:.*after (\S+))?',z)
        if not m or m[3]=='-' or not lo<=int(m[2])<=hi or float(m[3])>=20: continue
        if m[10] and m[10]!='-' and float(m[10])>=20: continue
        v=[m[i] for i in range(4,10)]
        if set(v)=={'-'}: continue
        x=[0 if a=='-' else float(a) for a in v]; R.append((int(m[2]),m[1],(x[0]+x[1])/2,(x[2]+x[3])/2,x[4],x[5]))
random.seed(3)
def diff(R,i):
    k=defaultdict(lambda:{'vendor':[],'own':[]})
    for r in R: k[r[0]][r[1]].append(r[i])
    d=[(sum(v['own'])/len(v['own'])-sum(v['vendor'])/len(v['vendor'])) for v in k.values() if v['vendor'] and v['own']]
    return sum(d)/len(d)
def shuffled(R):
    k=defaultdict(list)
    for r in R: k[r[0]].append(r)
    o=[]
    for v in k.values():
        n=[r[1] for r in v]; random.shuffle(n); o+=[(r[0],q)+r[2:] for r,q in zip(v,n)]
    return o
print('rounds vendor',sum(r[1]=='vendor' for r in R),'own',sum(r[1]=='own' for r in R))
for c in sorted({r[0] for r in R}):
    print(' channel',c,' '.join('%s n=%d %s'%(f,len(S),'/'.join('%.0f'%(sum(r[i] for r in S)/len(S)) for i in (2,3,4,5)) if S else '-') for f in ('vendor','own') for S in [[r for r in R if r[0]==c and r[1]==f]]))
for i,n in ((2,'Download'),(3,'Upload'),(4,'fwd down'),(5,'fwd up')):
    d=diff(R,i); p=sum(abs(diff(shuffled(R),i))>=abs(d) for _ in range(4000))/4000; print(f'{n}: own minus vendor {d:+.1f} Mbit/s, p={p:.3f}')
