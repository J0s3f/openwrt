# p20.py FILE : difference own-vendor per round and channel, sign test (permutation)
import sys,re,random
from collections import defaultdict
D=defaultdict(list)
for z in open(sys.argv[1],encoding='utf-8'):
    m=re.match(r'\S+ (vendor|own) (\d+) \d+ wait \S+ down (\S+) (\S+) up (\S+) (\S+) fwd (\S+) (\S+)',z)
    if m: x=[0 if v=='-' else float(v) for v in m.groups()[2:]]; D[m[1],int(m[2])].append(((x[0]+x[1])/2,(x[2]+x[3])/2,x[4],x[5]))
random.seed(1)
for i,n in enumerate(('Download','Upload','fwd down','fwd up')):
    d=[e[i]-o[i] for c in range(1,14) for o,e in zip(D['vendor',c],D['own',c])]; t=abs(sum(d))
    p=sum(abs(sum(random.choice((1,-1))*v for v in d))>=t for _ in range(20000))/20000; print(n,'pairs',len(d),'mean %+.1f p=%.4f'%(sum(d)/len(d),p))
