# txst.py PCAP STEP : results of transmitted frames per step
import struct,sys,collections
d=open(sys.argv[1],'rb').read(); step=float(sys.argv[2]); o=24; t0=None; B=collections.defaultdict(lambda: collections.defaultdict(lambda:[0,0]))
while o+16<=len(d):
    s,u,c,l=struct.unpack_from('<IIII',d,o); p=d[o+16:o+16+c]; o+=16+c; t=s+u/1e6; t0=t0 or t
    i=p.find(b'\x88\xb5')
    if i<0 or p[i+3]!=0x12: continue
    n=struct.unpack_from('<H',p,i+6)[0]; q=p[i+12:i+12+min(n,len(p)-i-12)]
    for k in range(12,len(q)-3,4):
        w=struct.unpack_from('<I',q,k)[0]
        if not w&1 or not w&0x80 or (w>>8&255)==255: continue
        ph=w>>30; m=w>>16&0x7f; key='M%d'%m if ph>=2 else 'L%d'%m
        r=B[int((t-t0)/step)][key]; r[0]+=1; r[1]+=bool(w&0x20)
for k in sorted(B):
    x=B[k]; a=sum(v[0] for v in x.values()); g=sum(v[1] for v in x.values())
    print('%3d s  %5d frames  lost %5d  | '%(k*step,a,a-g)+'  '.join('%s %d%%/%d'%(m,100*v[1]/v[0],v[0]) for m,v in sorted(x.items(),key=lambda e:-e[1][0])[:7]))
