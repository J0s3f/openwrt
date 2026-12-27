# raw2.py FILE : gaps between the RTS of the client and what happens in them
import sys
from yield_lib import load_
N={0x94:'BA',0xd4:'ACK',0xc4:'CTS',0xb4:'RTS',0x80:'Bcn',0x48:'Null',0xc8:'QNull',0xe4:'CFE',0x88:'QoS',0x84:'BAR'}
r=load_(sys.argv[1]); w=[]; end=None; seen=None
for i,x in enumerate(r):
    if x[7]==1 and x[1]==0xb4:
        if end is not None: w.append((x[0]-r[end][0],end,i)); end=None
    elif x[7]==0 and x[1] in(0xc4,0x94) and end is None: end=i
w.sort(reverse=True); print('longest:',[(a//1000,c-b) for a,b,c in w[:12]])
for a,b,c in w[:2]:
    p=r[b][0]; print('---',a//1000,'ms')
    for x in r[b:min(c+1,b+45)]: print('%6d %s %s sn %d b%d %d'%(x[0]-p,'L' if x[7] else 'A',N.get(x[1],hex(x[1])),x[5],x[6],x[3]),end=' | '); p=x[0]
    print()
