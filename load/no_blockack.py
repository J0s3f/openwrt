# the frames told ok without a block ack, grouped, with the events around the first of each group
import sys,collections; sys.path.insert(0,'load')
from declog import load
ev=load(sys.argv[1]); by={}; sn={}; bad=[]; lastba={}
for i,e in enumerate(ev):
    if e[0]=='F':
        f=dict(i=i,ring=e[1],sn=e[2],tid=e[4],bit=e[5],seq=e[6],ba=None,told=None,wcid=e[7],pid=e[9]); by[(e[1],e[6])]=f
        if e[3]==0x88 and e[8]: sn[(e[7],e[4],e[2])]=f
    elif e[0]=='B':
        lastba[e[2]]=(i,e[3],e[5])
        for k in range(64):
            if e[4]>>k&1:
                f=sn.get((e[1],e[2],(e[3]+k)&4095))
                if f and f['ba'] is None: f['ba']=i
    elif e[0]=='R':
        f=by.get((e[1],e[2]))
        if f and f['told'] is None: f['told']=(i,e[3],dict(lastba))
for f in by.values(): pass
L=[]
seen=collections.OrderedDict()
for i,e in enumerate(ev):
    if e[0]=='F':
        f=None
b2={}
for i,e in enumerate(ev):
    if e[0]=='F': b2[(e[1],e[6])]=(i,e)
    elif e[0]=='R' and e[3]&1 and e[3]>>5&1 and e[3]>>6&1:
        g=b2.get((e[1],e[2]))
        if g and g[1][3]==0x88 and g[1][8]:
            # was there a BA with this SN between queueing and 200 events after the result?
            ok=False
            for j in range(g[0],min(i+60,len(ev))):
                b=ev[j]
                if b[0]=='B' and b[1]==g[1][7] and b[2]==g[1][4] and (g[1][2]-b[3]&4095)<64 and b[4]>>(g[1][2]-b[3]&4095)&1: ok=True;break
            if not ok: L.append((i,e[1],g[1][4],g[1][2],e[2]))
print(len(L)); grp=[]
for x in L:
    if grp and x[0]-grp[-1][-1][0]<400 and x[2]==grp[-1][-1][2]: grp[-1].append(x)
    else: grp.append([x])
for g in grp: print('events %d..%d ring %d tid %d SN %s'%(g[0][0],g[-1][0],g[0][1],g[0][2],[x[3] for x in g]))
g=grp[0]; a=g[0][0]
for i in range(a-int(sys.argv[2]),g[-1][0]+int(sys.argv[3])):
    e=ev[i]
    if e[0]=='S' and e[1]==g[0][1]: v=e[4]; print(i,'S t %d %s ok %d pid %x rate %04x'%(e[3],'agg' if v>>6&1 else 'single',v>>5&1,v>>1&15,v>>16))
    elif e[0]=='B': print(i,'BA tid %d ssn %d..%d bm %016x t %d'%(e[2],e[3],e[3]+63&4095,e[4],e[5]))
    elif e[0]=='R' and e[1]==g[0][1]: f=b2.get((e[1],e[2])); print(i,'  told seq %d %s'%(e[2],'ok' if e[3]>>5&1 else 'fail'))
