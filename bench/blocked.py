# blocked.py FILE... : HT40 rounds with a blocked client (wait >=20 ms): down/up per firmware, permutation test
import sys,re,random
R=[]
for p in sys.argv[1:]:
    for z in open(p,encoding='utf-8',errors='ignore'):
        m=re.match(r'\S+ (vendor|own) (\d+) 40 wait ([\d.]+) down (\S+) (\S+) up (\S+) (\S+)',z)
        if m and float(m[3])>=20:
            x=[0 if v=='-' else float(v) for v in m.groups()[3:7]]; R.append((m[1],int(m[2]),(x[0]+x[1])/2,(x[2]+x[3])/2))
random.seed(2)
for i,n in ((2,'Download'),(3,'Upload')):
    f=lambda R:sum(r[i] for r in R if r[0]=='own')/sum(r[0]=='own' for r in R)-sum(r[i] for r in R if r[0]=='vendor')/sum(r[0]=='vendor' for r in R)
    d=f(R); k=0
    for _ in range(20000):
        q=[r[0] for r in R]; random.shuffle(q); k+=abs(f([(a,)+r[1:] for a,r in zip(q,R)]))>=abs(d)
    print(n,'vendor',sorted(round(r[i],1) for r in R if r[0]=='vendor'),'own',sorted(round(r[i],1) for r in R if r[0]=='own'),f'difference {d:+.1f} p={k/20000:.4f}')
