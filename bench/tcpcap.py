# tcpcap.py NAME : pauses over 40 ms and what happened before and after
import struct,sys
d=open('bench/tcp-%s.pcap'%sys.argv[1],'rb').read(); o=24; P=[]
while o+16<=len(d):
    s,u,c,l=struct.unpack_from('<IIII',d,o); p=d[o+16:o+16+c]; o+=16+c
    if len(p)<54 or p[12:14]!=b'\x08\x00': continue
    h=14+(p[14]&15)*4; ln=struct.unpack_from('>H',p,16)[0]; sp,dp,sq,ak=struct.unpack_from('>HHII',p,h); th=(p[h+12]>>4)*4; w=struct.unpack_from('>H',p,h+14)[0]
    opt=p[h+20:h+th]; sack=[]; i=0
    while i<len(opt):
        k=opt[i]
        if k==0: break
        if k==1: i+=1; continue
        if i+1>=len(opt) or opt[i+1]<2: break
        if k==5: sack=[struct.unpack_from('>I',opt,j)[0] for j in range(i+2,min(i+opt[i+1],len(opt)-3),4)]
        i+=opt[i+1]
    P.append((s+u/1e6,dp==5002,sq,ak,(ln-(p[14]&15)*4-th),w,sack))
t0=P[0][0]; hi=0; retr=ooo=0; b=min(p[2] for p in P if p[1])
for p in P:
    if p[1] and p[4]>0:
        e=(p[2]+p[4]-b)&0xffffffff
        if ((p[2]-b)&0xffffffff)<hi: retr+=1
        elif ((p[2]-b)&0xffffffff)>hi: ooo+=1
        hi=max(hi,e)
D=[p for p in P if p[1] and p[4]>0]; A=[p for p in P if not p[1]]
print('data %d (mean %d bytes) ACKs %d with SACK %d, repeated %d, gaps %d'%(len(D),sum(p[4] for p in D)/len(D),len(A),sum(bool(p[6]) for p in A),retr,ooo))
gaps=[i for i in range(1,len(P)) if P[i][0]-P[i-1][0]>.04]; print('pauses >40 ms:',len(gaps),'together %.1f s'%sum(P[i][0]-P[i-1][0] for i in gaps))
for i in gaps[:int(sys.argv[2]) if len(sys.argv)>2 else 3]:
    print('--- at %.3f s, %d ms'%(P[i-1][0]-t0,1000*(P[i][0]-P[i-1][0])))
    for p in P[max(0,i-9):i+4]: print('  %.4f %s seq %d len %d ack %d win %d %s'%(p[0]-t0,'->' if p[1] else '<-',(p[2]-b)&0xffffffff if p[1] else 0,p[4],(p[3]-b)&0xffffffff if not p[1] else 0,p[5],[(x-b)&0xffffffff for x in p[6]]))
