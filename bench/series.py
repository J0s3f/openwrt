# series.py FILE : table from the VALUE lines of series.sh
import sys,statistics as s
d={}
for l in open(sys.argv[1],encoding='utf-8',errors='replace'):
    p=l.split()
    if len(p)>=9 and p[1]=='VALUE':
        try: d.setdefault((int(p[3]),p[2]),[]).append((float(p[6]),float(p[8])))
        except ValueError: d.setdefault((int(p[3]),p[2]+'-without'),[]).append(0)
print('channel |  vendor up  down  n | own up  down  n')
for k in sorted({x[0] for x in d}):
    o,e=d.get((k,'vendor'),[]),d.get((k,'own'),[]); f=lambda v,i:'%5.1f'%s.mean(a[i] for a in v) if v else '    -'
    print('%5d |     %s   %s %2d |     %s   %s %2d   %s'%(k,f(o,0),f(o,1),len(o),f(e,0),f(e,1),len(e),' '.join('%s:%d'%(x[1],len(d[x])) for x in d if x[0]==k and 'without' in x[1])))
for n in ('vendor','own'):
    v=[a for x in d if x[1]==n for a in d[x]]
    if v: print(n,'total up %.1f down %.1f n=%d'%(s.mean(a[0] for a in v),s.mean(a[1] for a in v),len(v)))
