# rxlog.py FILE : evaluates a receive log of a test firmware, duplicates and signal
import struct,sys,collections
d=open(sys.argv[1] if len(sys.argv)>1 else 'bench/rxlog.bin','rb').read(); rec=[]
for i in range(0,len(d)-23,24):
    us=struct.unpack_from('<I',d,i)[0]; fc,sq,w0,w1,w2,w3=struct.unpack_from('<HHIIII',d,i+4)
    if us: rec.append((us,fc,sq>>4,w0,w1,w2,w3))
q=[r for r in rec if (r[1]&0xfc)==0x88]; print(len(rec),'frames,',len(q),'QoS data, duration %.2f s'%((rec[-1][0]-rec[0][0])/1e6))
seen={}; dup=0; retry=0; gaps=0; last=None; dt=[]; runs=[]; cur=0
for n,r in enumerate(q):
    s=r[2]; R=r[1]>>11&1; retry+=R
    if s in seen and r[0]-seen[s]<500000: dup+=1; dt.append(r[0]-seen[s]); cur+=1
    else:
        if cur: runs.append(cur); cur=0
    seen[s]=r[0]
print('double %d (%.1f %%), Retry-Bit %d'%(dup,100*dup/len(q),retry)); dt.sort()
print('distance vendor->duplicate ms: median %.1f, 90%% %.1f'%(dt[len(dt)//2]/1e3,dt[len(dt)*9//10]/1e3)); print('length of the runs of duplicates:',sorted(collections.Counter(runs).items()))
print('MCS:',collections.Counter(r[4+0]>>16&0x7f for r in q).most_common(6)); print('example',[hex(x) for x in q[100]])
if '-v' in sys.argv:
    p=None
    for r in q[1000:1160]: print(r[0]-(p or r[0]),r[2],'R' if r[1]>>11&1 else '',hex(r[4])); p=r[0]
