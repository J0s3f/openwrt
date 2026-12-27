# airtime.py FILE... : how the client spends its time
import sys,statistics as st,collections
from yield_lib import load_
for f in sys.argv[1:]:
    r=load_(f); T=r[-1][0]-r[0][0]; send=fail=wait=0; nf=[];w=[];ft=[]
    end=None; first=None; n=0; mode='idle'; apac=0
    for i,x in enumerate(r):
        lap=x[7]==1; ty=x[1]
        if lap and ty==0xb4:
            if first is None:
                first=x[0]
                if end is not None: wait+=x[0]-end; w.append(x[0]-end)
                n=1
            else: n+=1
        elif not lap and ty==0xc4 and first is not None:
            fail+=x[0]-first; ft.append(x[0]-first); nf.append(n-1); first=None; end=x[0]
        elif not lap and ty==0x94:
            v=r[i-1]
            if v[7]==0 and v[1] in(0xc4,0x94) and x[0]-v[0]<4300: send+=x[0]-v[0]
            end=x[0]
            if first is not None: first=None
    q=lambda v,p:sorted(v)[int(len(v)*p)] if v else 0
    print('%-5s sends %3.0f%% asks %3.0f%% waits %3.0f%% | accesses/s %3.0f in vain per access %.2f, asking mean %.0f 90%% %.0f us | waiting median %.0f mean %.0f 90%% %.0f us'%(f.split('air-')[1][:-4],100*send/T,100*fail/T,100*wait/T,len(ft)/T*1e6,st.mean(nf),st.mean(ft),q(ft,.9),q(w,.5),st.mean(w),q(w,.9)))
