# direct.py FILE [SINCE] : pairs vendor/own (same channel, one right after the other); mean and sign test, exact or sampled
import sys,re,random,itertools
D={}
for z in open(sys.argv[1],encoding='utf-8'):
    m=re.match(r'\S+ (vendor|own) (\d+) 40 wait (\S+) down (\S+) (\S+) up (\S+) (\S+) pair (\d+) after (\S+)',z)
    if m:
        x=[0 if v=='-' else float(v) for v in m.groups()[2:7]]; n=float(m[9]) if m[9]!='-' else 0
        D.setdefault(int(m[8]),{})[m[1]]=(int(m[2]),(x[1]+x[2])/2,(x[3]+x[4])/2,max(x[0],n)>=20)
P=[v for v in D.values() if len(v)==2]
def test(d):
    k=len(d); t=abs(sum(d))
    if k<=16: q=itertools.product((1,-1),repeat=k); n=2**k
    else: random.seed(1); q=(tuple(random.choice((1,-1)) for _ in d) for _ in range(50000)); n=50000
    return sum(abs(sum(s*v for s,v in zip(a,d)))>=t-1e-9 for a in q)/n
def row(n,S):
    if not S: return
    o=[]
    for i,t in ((1,'down'),(2,'up')):
        a=[v['vendor'][i] for v in S]; b=[v['own'][i] for v in S]; o.append('%s %.1f / %.1f p=%.3f'%(t,sum(a)/len(a),sum(b)/len(b),test([y-x for x,y in zip(a,b)])))
    print(f'{n}: {len(S)} pairs, vendor / own',' | '.join(o))
for c in sorted({v['vendor'][0] for v in P}): row(f'channel {c}',[v for v in P if v['vendor'][0]==c])
row('all',P); row('both free',[v for v in P if not v['vendor'][3] and not v['own'][3]])
print('blocked only vendor',sum(v['vendor'][3] and not v['own'][3] for v in P),'only own',sum(v['own'][3] and not v['vendor'][3] for v in P),'both',sum(v['own'][3] and v['vendor'][3] for v in P))
