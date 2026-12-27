# puts the log of the ESP32 and a capture of the link to the chip on one time axis
import struct,sys
d=open('bench/rx3.pcap','rb').read(); o=24; t0=None; rx=[]; st=[]
while o+16<=len(d):
    s,u,c,l=struct.unpack_from('<IIII',d,o); p=d[o+16:o+16+c]; o+=16+c; t=s+u/1e6; t0=t0 or t; t-=t0
    i=p.find(b'\x88\xb5')
    if i<0: continue
    if p[i+3]==0x11:
        if p[i+0x22]==0x94: rx.append(t)
    elif p[i+3]==0x12:
        n=struct.unpack_from('<H',p,i+6)[0]; q=p[i+12:i+12+min(n,len(p)-i-12)]
        for k in range(12,len(q)-3,4):
            w=struct.unpack_from('<I',q,k)[0]
            if w&1 and w&0x80 and (w>>8&255)!=255: st.append((t,bool(w&0x20)))
N=int(max(rx)/.025)+2; a=[0]*N
for t in rx: a[int(t/.025)]+=1
for port in ('ttyACM0','ttyUSB0'):
    R=[list(map(int,l.split())) for l in open('bench/reg/raw-%s.txt'%port) if l[:1].isdigit() and len(l.split())==9]
    e={r[0]//25:r for r in R}; best=None
    for off in range(-600,600):
        x=[(a[k],e[k+off][7]) for k in range(N) if k+off in e]
        if len(x)<600: continue
        mx=sum(p for p,_ in x)/len(x); my=sum(q for _,q in x)/len(x)
        c=sum((p-mx)*(q-my) for p,q in x)/((sum((p-mx)**2 for p,_ in x)*sum((q-my)**2 for _,q in x))**.5+1e-9)
        if not best or c>best[0]: best=(c,off)
    off=best[1]; print(port,'match %.2f offset %d ms'%(best[0],off*25))
    # storms: sequence of messages about lost frames only; air time before that up to the last ack
    rows=[]; f=[t for t,ok in st if not ok]; cl=[]
    for t in f:
        if cl and t-cl[-1][1]<.12: cl[-1][1]=t
        else: cl.append([t,t])
    for b0,b1 in cl:
        prev=max([t for t in rx if t<b0-.002],default=0); beg=max(prev,b0-.12); k0,k1=int(beg/.025)+1,int(b1/.025)
        z=[e[k+off] for k in range(k0,k1) if k+off in e]
        if z: rows.append((beg,b1-beg,len(z),sum(r[2] for r in z),sum(r[7] for r in z),sum(r[1] for r in z),sum(r[8] for r in z)))
    T=sum(r[2] for r in rows)*25
    if T: print(' in storms (%d, %d ms): router data %.1f per 100 ms, client acks %.1f, Beacons %.1f, foreign %.1f'%(len(rows),T,*[sum(r[i] for r in rows)*100/T for i in (3,4,5,6)]))
    g=[e[k+off] for k in range(N) if k+off in e and a[k]>=6]
    print(' normal (%d ms): router data %.1f per 100 ms, client acks %.1f, Beacons %.1f, foreign %.1f'%(len(g)*25,*[sum(r[i] for r in g)*4/max(1,len(g)) for i in (2,7,1,8)]))
    print('  single (start s, duration ms, AP data, client):',' '.join('%.1f:%d:%d:%d'%(r[0],r[1]*1000,r[3],r[4]) for r in rows[:28]))
