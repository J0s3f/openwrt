# yield_len.py FILE... : yield of air time of the client's aggregates by length; progress from BA to BA
import sys,statistics as st,collections
def load_(f):
    r=[]
    for l in open(f):
        p=l.split()
        if len(p)==8:
            try: r.append((int(p[0]),int(p[1],16),int(p[2],16),int(p[3]),int(p[4],16),int(p[5]),int(p[6]),int(p[7])))
            except ValueError: pass
    return r
G=collections.defaultdict(list)
for f in sys.argv[1:]:
    r=load_(f); k=f.split('air-')[1][:2]
    ba=[i for i,x in enumerate(r) if x[7]==0 and x[1]==0x94]
    for a,i in zip(ba,ba[1:]):
        v=r[i-1]
        if v[7]!=0 or v[1] not in(0xc4,0x94): continue
        dt=r[i][0]-v[0]; ds=(r[i][5]-r[a][5])%4096
        if dt<4300 and ds<=64: G[k].append((dt,ds))
    # gaps: time without on aggregate/CTS of the client
for k,v in G.items():
    L=[d for t,d in v if 3550<=t<=3850]; A=sum(t for t,_ in v); S=sum(d for _,d in v)
    h=collections.Counter(min(d//6*6,42) for d in L)
    print('%s long aggregates %4d: progress mean %.1f median %d | all: %.0f us per packet | distribution'%(k,len(L),st.mean(L),st.median(L),A/S),dict(sorted(h.items())))
