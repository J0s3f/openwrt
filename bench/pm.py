# pm.py PCAP : power save bit of the client in a capture of the link to the chip
import struct,sys
d=open(sys.argv[1],'rb').read(); o=24; t0=None; L=[]
while o+16<=len(d):
    s,u,c,l=struct.unpack_from('<IIII',d,o); p=d[o+16:o+16+c]; o+=16+c; t=s+u/1e6; t0=t0 or t
    i=p.find(b'\x88\xb5')
    if i<0 or p[i+3]!=0x11: continue
    f=p[i+0x22:]; L.append((t-t0,f[0],f[1]>>4&1,struct.unpack_from('<H',f,22)[0]>>4 if len(f)>23 else -1))
a,b=float(sys.argv[2]),float(sys.argv[3]); pm=None; last=0
for k,(t,ty,q,sq) in enumerate(L):
    gap=t-last; last=t
    if a<=t<=b and (ty in(0xc8,0x48,0xd0,0xb0,0x00,0x40) or (gap>.09)):
        print('%.4f %s PM=%d %s'%(t,{0xc8:'QoS-Null',0x48:'Null',0xd0:'Action',0x88:'data',0x94:'BA',0x40:'Probe'}.get(ty,hex(ty)),q,'after %d ms silence'%(gap*1000) if gap>.05 else ''))
print('PM=1 total:',sum(x[2] for x in L),'of',len(L),{hex(t):sum(1 for x in L if x[1]==t and x[2]) for t in {x[1] for x in L}})
