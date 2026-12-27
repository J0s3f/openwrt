# plays the rule "a success belongs to the first frame that a block ack has confirmed, a failure to the first one
# that none has" on a log, and compares both rules with the block acks that were there before the result
import sys,collections; sys.path.insert(0,'load')
from declog import load
RING=0xfa14
def run(fn,look=1):
    ev=load(fn); op=collections.defaultdict(list); st=collections.Counter(); done=set()
    def ba(e):
        q=RING>>2*(e[2]&7)&3
        for f in op[(q,e[1],1+(e[2]&1))]:
            d=(f['sn']-e[3])&4095
            if d<64 and e[4]>>d&1: f['ba']=True
    for t,e in enumerate(ev):
        if e[0]=='F':
            pid=e[9]>>2; op[(e[1],e[7] if e[3]==0x88 else (e[7],e[8]),pid)].append(dict(seq=e[6],sn=e[2],amp=e[5],ba=False,qos=e[3]==0x88))
        elif e[0]=='B':
            if t not in done: ba(e)
        elif e[0]=='S':
            v=e[4]; k=(v>>1&3,v>>8&255 if v>>3&3!=3 else (v>>8&255,v>>7&1),v>>3&3); L=op[k]; ok=v>>5&1; agg=v>>6&1
            if not L: st['no frame']+=1; continue
            # scan the ring: block acks that came at the same time, but were logged behind the results
            if look:
                for u in range(t+1,min(t+40,len(ev))):
                    if ev[u][0]=='B' and u not in done and (ev[u][5]-e[3]&0xffff)<=look: ba(ev[u]); done.add(u)
            want=bool(ok and agg); c=[f for f in L if f['ba']==want]
            old=L[0]; new=c[0] if c else L[0]
            st['results']+=1
            if old is not new: st['another frame than before']+=1
            if not c: st['no candidate: agg %d ok %d'%(agg,ok)]+=1
            if agg:
                st['old rule: failed told as ok' ]+=bool(ok and not old['ba'])
                st['old rule: ok told as failed']+=bool(not ok and old['ba'])
                st['new rule: failed told as ok']+=bool(ok and not new['ba'])
                st['new rule: ok told as failed']+=bool(not ok and new['ba'])
            L.remove(new)
    print(fn); [print('  %7d %s'%(v,k)) for k,v in sorted(st.items())]
for a in sys.argv[2:]: run(a,int(sys.argv[1]))
