# stalls.py FILE... : pauses without on RTS of the client after a BA, longer than 12 ms
import sys
from yield_lib import load_
N={0x94:'BA',0xd4:'ACK',0xc4:'CTS',0xb4:'RTS',0x80:'Bcn',0x48:'Null',0xc8:'QNull',0xe4:'CFE',0x88:'QoS',0x84:'BAR'}
for f in sys.argv[1:]:
    r=load_(f); T=r[-1][0]-r[0][0]; last=None; tot=0; out=[]
    for i,x in enumerate(r):
        if x[7]==0 and x[1]==0x94: last=i
        if x[7]==1 and x[1]==0xb4 and last is not None:
            g=x[0]-r[last][0]
            if g>12000: tot+=g; out.append((r[last][0]-r[0][0],g,[(N.get(y[1],hex(y[1])),'L' if y[7] else 'A',y[0]-r[last][0]) for y in r[last+1:i+1]]))
            last=None
    print('%-5s %d pauses, together %.0f%% of time'%(f.split('air-')[1][:-4],len(out),100*tot/T))
    if '-v' in sys.argv[0:1] or len(sys.argv)<4:
        for t,g,z in out: print('  at %4d ms: %3d ms:'%(t/1000,g/1000),' '.join('%s%s@%.1f'%(a,b,c/1000) for b,a,c in z[:16]))
