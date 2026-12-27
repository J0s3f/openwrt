# misfit.py LOG... : results that fit no open frame, with what happened around them
import sys,collections; sys.path.insert(0,'load')
from declog import load
for fn in sys.argv[1:]:
    ev=load(fn); openf=collections.OrderedDict(); c=collections.Counter(); ex=[]; res={}
    # results AGG=0 against frames without the bit that are silent open; phy of these results
    for i,e in enumerate(ev):
        if e[0]=='F': openf[(e[1],e[6])]=(i,e)
        elif e[0]=='S':
            v=e[4]
            if not v>>6&1:
                k=[f for (r,s),(j,f) in openf.items() if r==e[1] and f[9]==(v>>1&15) and f[7]==(v>>8&255) and not f[5]]
                kind='fits' if k else 'MISFIT'; c[(kind,['CCK','OFDM','HT','GF'][v>>30],'mcs%d'%(v>>16&127),'ok' if v>>5&1 else 'fail')]+=1
                if not k: ex.append((i,e))
        elif e[0]=='R': openf.pop((e[1],e[2]),None)
    print(fn); 
    for k,n in sorted(c.items()): print('  ',n,k)
    print('  examples at',[x[0] for x in ex[:6]])
