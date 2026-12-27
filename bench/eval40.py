# eval40.py FILE : means of both firmwares per channel from the lines of s40.sh
import sys,statistics as st
from collections import defaultdict
R=defaultdict(list)
for z in open(sys.argv[1]):
    f=z.split()
    if len(f)<15 or f[1] not in('vendor','own'): continue
    z=lambda i:float(f[i]) if f[i] not in('-','') else 0.0
    R[(f[1],int(f[2]))].append(dict(w=z(5),rd=(z(7)+z(8))/2,ru=(z(10)+z(11))/2,nd=z(13),nu=z(14)))
K=('rd','ru','nd','nu'); m=lambda f,c,k:st.mean(x[k] for x in R[(f,c)])
print('channel | down o/e | up o/e | fwd down o/e | fwd up o/e | delay o ; e')
C=sorted({c for f,c in R if R[('vendor',c)] and R[('own',c)]})
for c in C: print('%2d | '%c+' | '.join('%5.1f /%5.1f'%(m('vendor',c,k),m('own',c,k)) for k in K)+' | %s ; %s'%('/'.join('%.0f'%x['w'] for x in R[('vendor',c)]),'/'.join('%.0f'%x['w'] for x in R[('own',c)])))
print('all | '+' | '.join('%5.1f /%5.1f'%(st.mean(m('vendor',c,k) for c in C),st.mean(m('own',c,k) for c in C)) for k in K))
for g,n in ((20,'client gets to sending (<20 ms)'),):
    for f in('vendor','own'):
        X=[x for (ff,c),l in R.items() if ff==f for x in l if x['w']<g]; print(n,f,len(X),' '.join('%s %.1f'%(k,st.mean(x[k] for x in X)) for k in K))
    P=[(c,[x for x in R[('vendor',c)] if x['w']<g],[x for x in R[('own',c)] if x['w']<g]) for c in C]; P=[p for p in P if p[1] and p[2]]
    print('  channels',[p[0] for p in P],' '.join('%s %.1f/%.1f'%(k,st.mean(st.mean(x[k] for x in p[1]) for p in P),st.mean(st.mean(x[k] for x in p[2]) for p in P)) for k in K))
