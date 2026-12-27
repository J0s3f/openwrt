# block.py FILE... : how often the client waits >=20 ms at 40 MHz, per firmware; exact Fisher test, also per group of channels
import sys,re
from math import comb
from collections import defaultdict
R=[]
for p in sys.argv[1:]:
    for z in open(p,encoding='utf-8',errors='ignore'):
        m=re.match(r'(\d\d:\d\d:\d\d) (vendor|own) (\d+) 40 wait ([\d.]+|-)',z)
        if m and m[4]!='-': R.append((p,m[1],m[2],int(m[3]),float(m[4])))
def f(a,b,c,d):
    n=a+b+c+d; r=a+b; k=a+c; g=lambda x: comb(r,x)*comb(n-r,k-x)/comb(n,k); p0=g(a)
    return sum(g(x) for x in range(max(0,k-(n-r)),min(r,k)+1) if g(x)<=p0*1.0000001)
def t(name,S):
    c=defaultdict(int)
    for r in S: c[r[2],r[4]>=20]+=1
    a,b,x,y=c['vendor',True],c['vendor',False],c['own',True],c['own',False]
    print(f"{name}: vendor {a}/{a+b} blocked, own {x}/{x+y} blocked, p={f(a,b,x,y):.2f}")
t('all',R); t('channel 1-8',[r for r in R if r[3]<9]); t('channel 9-13',[r for r in R if r[3]>8])
for p in sys.argv[1:]: t(p,[r for r in R if r[0]==p])
# neighbours in time: does the state change with the firmware or within one?
for w in ('same Firmware','other firmware'):
    g=n=0
    for u,v in zip(R,R[1:]):
        if u[0]!=v[0] or (u[2]==v[2])!=(w=='same Firmware'): continue
        n+=1; g+=(u[4]>=20)==(v[4]>=20)
    print(w,'right after same state',g,'/',n)
