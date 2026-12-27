# air2.py FILE... : RTS success, blocks, duration, frames per BA
import sys
for f in sys.argv[1:]:
    r=[]
    for l in open(f):
        p=l.split()
        if len(p)==8:
            try: r.append((int(p[0]),int(p[1],16),int(p[2],16),int(p[3]),int(p[4],16),int(p[5]),int(p[6]),int(p[7])))
            except ValueError: pass
    if len(r)<50: print(f,'idle'); continue
    T=(r[-1][0]-r[0][0])/1e6; L=[i for i,x in enumerate(r) if x[7]==1 and x[1]==0xb4]; ok=0; du=[]; g=[]
    for i in L:
        n=r[i+1] if i+1<len(r) else None
        if n and n[7]==0 and n[1]==0xc4 and n[0]-r[i][0]<400: ok+=1; du.append(r[i][5])
    ba=[x for x in r if x[7]==0 and x[1]==0x94]; lb=[x for x in r if x[7]==1 and x[1]==0x94]
    # distance CTS -> BA = duration of the aggregate
    for i,x in enumerate(r[:-1]):
        if x[7]==0 and x[1]==0xc4 and r[i+1][7]==0 and r[i+1][1]==0x94: g.append(r[i+1][0]-x[0])
    bits=[x[6] for x in ba]; z=lambda v:sorted(v)[len(v)//2] if v else 0
    print('%-22s RTS/s %4.0f answered %3.0f%% | AP-BA/s %4.0f frames per BA %.1f (64: %d%%) | aggregates us median %d mean %.0f | RTS duration %d | client-BA/s %.0f ACK/s %.0f | AP CTS dBm %.0f client RTS dBm %.0f'%(f.split('/')[-1],len(L)/T,100*ok/max(1,len(L)),len(ba)/T,sum(bits)/max(1,len(bits)),100*sum(b==64 for b in bits)/max(1,len(bits)),z(g),sum(g)/max(1,len(g)),z(du),len(lb)/T,sum(x[7]==1 and x[1]==0xd4 for x in r)/T,sum(x[3] for x in r if x[7]==0 and x[1]==0xc4)/max(1,sum(1 for x in r if x[7]==0 and x[1]==0xc4)),sum(r[i][3] for i in L)/max(1,len(L))))
