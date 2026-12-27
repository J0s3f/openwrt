# gaps.py PCAP : when frames get lost and what happens around it
import struct,sys
d=open(sys.argv[1],'rb').read(); a0,a1=float(sys.argv[2]),float(sys.argv[3]); o=24; t0=None; E=[]
while o+16<=len(d):
    s,u,c,l=struct.unpack_from('<IIII',d,o); p=d[o+16:o+16+c]; o+=16+c; t=s+u/1e6; t0=t0 or t; t-=t0
    i=p.find(b'\x88\xb5')
    if i<0: continue
    if p[i+3]==0x11: f=p[i+0x22:]; E.append((t,'rx','%02x'%f[0]))
    elif p[i+3]==0x12:
        n=struct.unpack_from('<H',p,i+6)[0]; q=p[i+12:i+12+min(n,len(p)-i-12)]
        ws=[struct.unpack_from('<I',q,k)[0] for k in range(12,len(q)-3,4)]
        ws=[w for w in ws if w&1 and w&0x80 and (w>>8&255)!=255]
        ok=[w>>16&0x7f for w in ws if w&0x20]; bad=[w>>16&0x7f for w in ws if not w&0x20]
        ints=struct.unpack_from('<I',q,0)[0]
        E.append((t,'st',(ok,bad,ints)))
# gaps: time without anything received from the client
last=None; G=[]
for t,k,x in E:
    if k=='rx':
        if last and t-last>0.02 and a0<=t<=a1: G.append((last,t-last))
        last=t
print('gaps >20 ms without receive:',len(G),' sum %.1f s'%sum(g for _,g in G))
print(' '.join('%.2f:%d'%(t,g*1000) for t,g in G[:70]))
import collections
fl=[t for t,k,x in E if k=='st' and x[1] and a0<=t<=a1]; cl=[]
for t in fl:
    if cl and t-cl[-1][1]<.1: cl[-1][1]=t; cl[-1][2]+=1
    else: cl.append([t,t,1])
print('losses:',' '.join('%.3f(%dms)'%(a,1000*(b-a)) for a,b,n in cl[:60]))
if len(sys.argv)>4:
    z=float(sys.argv[4])
    for t,k,x in E:
        if z-.05<=t<=z+.12: print('%.4f'%t,k,x if k=='rx' else 'ok %s bad %s ints %x'%(x[0][:9],x[1][:9],x[2]))
