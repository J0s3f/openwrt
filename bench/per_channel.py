# per_channel.py BW FILE... : all rounds of both firmwares per channel; mean, 95 % range of the difference (bootstrap), permutation test, Holm
import sys,re,random
from collections import defaultdict
B=sys.argv[1]; D=defaultdict(list); left=defaultdict(int)
for p in sys.argv[2:]:
    for z in open(p,encoding='utf-8'):
        m=re.match(r'\S+ (vendor|own) (\d+) (\d+) wait (\S+) down (\S+) (\S+) up (\S+) (\S+) fwd (\S+) (\S+)',z)
        if not m or m[3]!=B: continue
        v=m.groups()[4:10]
        if set(v)=={'-'}: left[m[1]]+=1; continue
        x=[0 if a=='-' else float(a) for a in v]; D[int(m[2]),m[1]].append(((x[0]+x[1])/2,(x[2]+x[3])/2,x[4],x[5],m[4]!='-' and float(m[4])>=20))
random.seed(4); mean=lambda v:sum(v)/len(v)
def test(a,b):
    d=mean(b)-mean(a); g=a+b; k=0
    for _ in range(4000):
        random.shuffle(g); k+=abs(mean(g[len(a):])-mean(g[:len(a)]))>=abs(d)-1e-9
    s=sorted(mean(random.choices(b,k=len(b)))-mean(random.choices(a,k=len(a))) for _ in range(4000)); return d,s[100],s[3899],k/4000
R=[]
for c in range(1,14):
    o,e=D[c,'vendor'],D[c,'own']
    if not o or not e: continue
    for i,n in ((0,'down'),(1,'up'),(2,'w-runt'),(3,'w-up')):
        a,b=[x[i] for x in o],[x[i] for x in e]; R.append((c,n,len(a),len(b),mean(a),mean(b),*test(a,b),sum(x[4] for x in o),sum(x[4] for x in e)))
o=sorted(R,key=lambda r:r[9]); H={}; m=0
for i,r in enumerate(o): m=max(m,min(1,r[9]*(len(o)-i))); H[r[0],r[1]]=m
for i,n in ((0,'down'),(1,'up'),(2,'w-runt'),(3,'w-up')):
    a=[mean([x[i] for x in D[c,'vendor']]) for c in range(1,14) if D[c,'vendor'] and D[c,'own']]; b=[mean([x[i] for x in D[c,'own']]) for c in range(1,14) if D[c,'vendor'] and D[c,'own']]
    if a: print('mean of all channels %-6s vendor %.1f own %.1f, own better on %d of %d'%(n,mean(a),mean(b),sum(y>=x for x,y in zip(a,b)),len(a)))
print(f'{B} MHz: channel, direction, n vendor/own, mean vendor / own, difference [95%], p, p after Holm, blocked vendor/own')
for r in R: print('%2d %-6s %d/%d  %5.1f / %5.1f  %+5.1f [%+.0f..%+.0f] p=%.3f holm=%.2f  %d/%d%s'%(*r[:10],H[r[0],r[1]],r[10],r[11],'  <<< weaker' if r[8]<0 else ''))
if left: print('without address, left out:',dict(left))
