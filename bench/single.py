# evaluates single.sh: level of single packets
R=[]
for l in open('bench/einzel.txt',errors='replace'):
    p=l.split()
    if len(p)==8:
        try: R.append((int(p[0]),int(p[1],16),int(p[2],16),int(p[3]),int(p[4],16),int(p[5]),int(p[6]),int(p[7])))
        except ValueError: pass
print(len(R),'packets'); t0=R[0][0]
N={0x80:'Beacon',0xd4:'ACK',0xc4:'CTS',0xb4:'RTS',0x94:'BA',0x84:'BAR',0x88:'QoS',0x08:'Data',0xe4:'CFE'}
import collections
# mean of each type every 200 ms
S=collections.OrderedDict()
for t,fc,f1,rs,rate,seq,pop,src in R:
    if src==0: S.setdefault((t-t0)//200000,{}).setdefault(N.get(fc,hex(fc)),[]).append(rs)
for k in S: print('%4.1fs '%(k*.2),'  '.join('%s %d: %d..%d (%d)'%(n,len(v),min(v),max(v),sum(v)/len(v)) for n,v in sorted(S[k].items())))
