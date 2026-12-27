# evaluates tssi.sh: transmit level at the router and at the ESP32 over time
import sys,statistics as st
for v in ('normal','minus6'):
    t=[l.split() for l in open('radio/tssi-run.txt') if l.startswith(v)]; 
    if not t: continue
    a=int(t[0][-1]); T={}
    try:
        for l in open(f'radio/tssi-{v}.txt'):
            p=l.split(); 
            if len(p)>4 and p[0].isdigit(): T[int(p[0])-a]=[int(x[4:],16)&31 for x in p[1:4] if x.startswith('B49=')]
        P={d:{int(l.split()[0])-a:list(map(int,l.split()[1:])) for l in open(f'radio/level-{v}-{d}.txt')} for d in ('ttyACM0','ttyUSB0')}
    except OSError: continue
    print('==',v,'seconds ab load start | TSSI | S3: Beacon data Client | ESP32: Beacon data Client')
    m=lambda D,s,i:(lambda x:'%6.1f'%st.mean(x) if x else '     -')([D[k][i] for k in range(s,s+10) if k in D and D[k][i]])
    for s in range(-30,215,10):
        q=[x for k in range(s,s+10) if k in T for x in T[k]]
        print('%4d | %4.1f |'%(s,st.mean(q) if q else 0),*(m(P['ttyACM0'],s,i) for i in range(3)),'|',*(m(P['ttyUSB0'],s,i) for i in range(3)))
