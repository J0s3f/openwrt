# overview.py 40MHZ_FILE 20MHZ_FILE COMPARE_FILE : channel by channel: all cells with a delay < 20 ms, 40 MHz and 20 MHz, download of both firmwares
import re,sys,collections
def read_(f):
    for l in open(f,encoding='utf-8'):
        m=re.match(r'(\S+) (vendor|own) (\d+) \d+ wait (\S+) down (\S+) (\S+) up (\S+) (\S+) fwd (\S+) (\S+)',l)
        if m:
            try: yield m[1],m[2],int(m[3]),float(m[4]),[float(x) for x in m.groups()[4:]]
            except ValueError: pass
for f in sys.argv[1:3]:
    print(f); d=collections.defaultdict(list)
    for t,fw,c,w,x in read_(f):
        if w<20: d[c,fw].append('%s:%s/%s|%s/%s'%(t[:5],*[('%.0f'%v) for v in x[:4]]))
    for k in sorted(d): print(k, ' '.join(d[k]))
s=collections.defaultdict(list)
for l in open(sys.argv[3],encoding='utf-8'):
    p=l.split()
    if len(p)>=8 and p[1]=='W': 
        try: s[int(p[3]),p[2]].append([float(v) for v in p[5:9]])
        except ValueError: pass
print('compare: up down fup fdown')
for c in range(1,14):
    o,e=[[sum(z)/len(z) for z in zip(*s[c,f])] if s[c,f] else [] for f in ('vendor','own')]
    print(c,len(s[c,'vendor']),len(s[c,'own']),' '.join('%.0f/%.0f'%z for z in zip(o,e)))
