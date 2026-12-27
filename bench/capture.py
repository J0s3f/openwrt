# capture.py FILE... : who sends what; distance and size of the acknowledged aggregates
import sys,collections
N={0x88:'QoS',0x94:'BA',0x84:'BAR',0xd4:'ACK',0xc4:'CTS',0xb4:'RTS',0x80:'Beacon',0x48:'Null',0xc8:'QoSNull',0xe4:'CFEnd'}
for f in sys.argv[1:]:
    r=[]
    for l in open(f,errors='ignore'):
        p=l.split()
        if len(p)==8:
            try: r.append((int(p[0]),int(p[1],16),int(p[2],16),int(p[3]),int(p[4],16),int(p[5]),int(p[6]),int(p[7])))
            except ValueError: pass
    if not r: print(f,'idle'); continue
    T=((r[-1][0]-r[0][0])&0xffffffff)/1e6; print(f'== {f}: {len(r)} frames in {T:.2f} s')
    c=collections.Counter((('AP','client')[x[7]],N.get(x[1],hex(x[1])),('HT-MCS%d'%(x[4]&127) if x[4]&128 else 'alt-%x'%x[4]),'retries' if x[2]&8 else '') for x in r)
    for k,v in sorted(c.items(),key=lambda t:-t[1])[:18]: print('   %-7s %-7s %-9s %-3s %6.0f/s'%(k+(v/T,)))
    ba=[x for x in r if x[1]==0x94 and x[7]==1]
    if len(ba)>2:
        g=sorted((b[0]-a[0])&0xffffffff for a,b in zip(ba,ba[1:])); n=sorted(x[6] for x in ba)
        print('   Block-ACKs from client %.0f/s, Bits on mean %.1f, distance median %d us, 90%% %d us, longest %d ms'%(len(ba)/T,sum(n)/len(n),g[len(g)//2],g[int(len(g)*.9)],g[-1]//1000))
