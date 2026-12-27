# told result against the block acks that were there when it was told (they are logged up to 100 us later)
import sys,collections; sys.path.insert(0,'load')
from declog import load
T=collections.Counter()
def run(fn):
    ev=[(x[0],33)+x[2:] if x[0]=='B' and x[1]==255 else x for x in load(fn)]; byseq={}; bysn={}; st=collections.Counter(); last=0
    fr=[]
    for t,e in enumerate(ev):
        if e[0]=='F':
            f=dict(ring=e[1],sn=e[2],fc=e[3],tid=e[4],amp=e[5],seq=e[6],wcid=e[7],ack=e[8],ba=None,told=None,rt=None)
            byseq[(e[1],e[6])]=f; fr.append(f)
            if e[3]==0x88 and e[8]: bysn[(e[7],e[4],e[2])]=f
        elif e[0]=='S': last=e[3]
        elif e[0]=='B':
            for k in range(64):
                if e[4]>>k&1:
                    f=bysn.get((e[1],e[2],(e[3]+k)&4095))
                    if f and f['ba'] is None and (f['told'] is None or (e[5]-f['rt']&0xffff)<25): f['ba']=t
        elif e[0]=='R':
            f=byseq.get((e[1],e[2]))
            if f and f['told'] is None: f['told']=e[3]; f['rt']=last
    for f in fr:
        if f['told'] is None: st['open at the end']+=1; continue
        if not f['told']&1: st['unknown']+=1; continue
        ok=f['told']>>5&1; agg=f['told']>>6&1
        st['frames with result']+=1
        if f['fc']!=0x88 or not f['ack'] or not agg: st['not in on A-MPDU']+=1; continue
        st['ring %d'%f['ring']]+=1
        st['A-MPDU ok' if ok else 'A-MPDU failed']+=1
        if ok and f['ba'] is None: st['WRONG: told ok, no block ack']+=1
        if not ok and f['ba'] is not None: st['WRONG: told failed, block ack']+=1
    T.update(st); print(fn,', '.join('%s %d'%(k,v) for k,v in sorted(st.items())))
for a in sys.argv[1:]: run(a)
print('ALL',', '.join('%s %d'%(k,v) for k,v in sorted(T.items())))
