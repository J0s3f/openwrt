# compares what the firmware told for each frame with the block acks from the air
import sys,collections; sys.path.insert(0,'load')
from declog import load
def run(fn,show=0):
    ev=load(fn); fr={}; byseq={}; bysn={}; end=len(ev)
    st=collections.Counter()
    for t,e in enumerate(ev):
        if e[0]=='F':
            f=dict(t=t,ring=e[1],sn=e[2],fc=e[3],tid=e[4],ampdu=e[5],seq=e[6],wcid=e[7],ack=e[8],pid=e[9],ba=None,told=None,rt=None)
            byseq[(e[1],e[6])]=f; fr[t]=f
            if e[3]==0x88 and e[8]: bysn[(e[7],e[4],e[2])]=f
        elif e[0]=='B':
            for k in range(64):
                if e[4]>>k&1:
                    f=bysn.get((e[1],e[2],(e[3]+k)&4095))
                    if f and f['ba'] is None: f['ba']=t
        elif e[0]=='R':
            f=byseq.get((e[1],e[2]))
            if f and f['told'] is None: f['told']=e[3]; f['rt']=t
    fails=collections.Counter(); late=0; bad=[]
    for f in fr.values():
        if f['told'] is None: st['open at the end']+=1; continue
        if not f['told']&1: st['told unknown']+=1; continue
        ok=f['told']>>5&1; agg=f['told']>>6&1
        st['told ok' if ok else 'told failed']+=1
        if f['fc']!=0x88 or not f['ack']: st['not QoS data']+=1; continue
        st['QoS data']+=1; st['agg']+=agg
        if agg or f['ba'] is not None:
            if ok and f['ba'] is None: st['TOLD OK, NOT IN ANY BLOCK ACK']+=1; bad.append(f)
            if not ok and f['ba'] is not None: st['TOLD FAILED, BUT RECEIVED']+=1; bad.append(f)
            if ok and f['ba'] is not None and f['ba']>f['rt']+12: st['told ok before the block ack']+=1
        if not ok: st['failed agg' if agg else 'failed single']+=1
    print(fn,len(ev),'events'); 
    for k,v in sorted(st.items()): print('  %7d %s'%(v,k))
    return ev,fr,bad
if __name__=='__main__':
    for a in sys.argv[1:]: run(a)
