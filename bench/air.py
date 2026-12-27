# air.py FILE : counts the frames that listen.py of the ESP32 has logged, per type and sender
import sys,collections
r=[]
for l in open(sys.argv[1]):
    p=l.split()
    if len(p)==8:
        try: r.append((int(p[0]),int(p[1],16),int(p[2],16),int(p[3]),int(p[4],16),int(p[5]),int(p[6]),int(p[7])))
        except ValueError: pass
N={0x88:'QoS',0x94:'BA',0x84:'BAR',0xd4:'ACK',0xc4:'CTS',0xb4:'RTS',0x80:'Beacon',0x48:'Null',0xc8:'QoSNull'}
c=collections.Counter((('AP','client')[x[7]],N.get(x[1],hex(x[1])),hex(x[4])) for x in r)
print(len(r),'frames in %.2f s'%((r[-1][0]-r[0][0])/1e6))
for k,v in sorted(c.items(),key=lambda t:-t[1])[:16]: print('  %-7s %-7s rate %-5s %5d'%(k+(v,)))
s=collections.defaultdict(list)
for x in r: s[(x[7],N.get(x[1],hex(x[1])))].append(x[3])
print({('AP','client')[k[0]]+' '+k[1]:round(sum(v)/len(v)) for k,v in s.items() if len(v)>3})
if len(sys.argv)>2:
    a=int(sys.argv[2]); p=r[a][0]
    for x in r[a:a+int(sys.argv[3])]: print('%6d %-6s %-6s %s seq %4d bits %2d %d dBm'%(x[0]-p,('AP','client')[x[7]],N.get(x[1],hex(x[1])),hex(x[4]),x[5],x[6],x[3])); p=x[0]
