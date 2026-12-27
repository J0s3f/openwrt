# rxwi.py PCAP [STEP] : signal, SNR and frequency offset of received frames
import struct,sys,collections,statistics as st
d=open(sys.argv[1],'rb').read(); step=float(sys.argv[2]) if len(sys.argv)>2 else 3
o=24; B=collections.defaultdict(list); t0=None
while o+16<=len(d):
    s,u,c,l=struct.unpack_from('<IIII',d,o); p=d[o+16:o+16+c]; o+=16+c; t=s+u/1e6
    i=p.find(b'\x88\xb5'); 
    if i<0 or p[i+3]!=0x11: continue
    w=p[i+0x12:i+0x22]; f=p[i+0x22:]
    if f[10:14]!=bytes.fromhex('8c1d96b6'): continue
    t0=t0 or t; w1=struct.unpack_from('<I',w,4)[0]
    B[int((t-t0)/step)].append((w[8],w[9],w[12],w[13],w[14],w1>>16&0x7f,w1>>30,f[0],bool(f[1]&8)))
print(' s     n  RSSI0 RSSI1  SNR0 SNR1 FOFF  MCS mean  types')
sg=lambda x:x-256 if x>127 else x
for k in sorted(B):
    r=B[k]; m=lambda i:st.mean(x[i] for x in r); ht=[x[5] for x in r if x[6]>=2]
    print('%3d %5d %6.1f %5.1f %5.0f %4.0f %5.1f %5.1f  %s retries %d%%'%(k*step,len(r),m(0),m(1),m(2),m(3),st.mean(sg(x[4]) for x in r),st.mean(ht) if ht else -1,dict(collections.Counter('%02x'%x[7] for x in r).most_common(3)),100*sum(x[8] for x in r)/len(r)))
