# tab.py FILE... : means of both firmwares per channel (download, upload, forwarded) as Markdown
import re,sys,collections
empty=collections.Counter(); d=collections.defaultdict(list); w=collections.defaultdict(list)
for f in sys.argv[1:]:
    for l in open(f,encoding='utf-8'):
        m=re.match(r'\S+ (vendor|own) (\d+) \d+ (?:wait (\S+) )?down (\S+) (\S+) up (\S+) (\S+) fwd (\S+) (\S+)',l)
        if not m: continue
        if set(m.groups()[3:])=={'-'}: empty[m[1]]+=1; continue  # round without on IP address, nothing measured
        k=(int(m[2]),m[1]); x=[float(v) if re.match(r'^[\d.]+$',v) else 0 for v in m.groups()[3:]]
        d[k].append(((x[0]+x[1])/2,(x[2]+x[3])/2,x[4],x[5]))
        if m[3]: w[k].append(m[3])
def mean_(v): return [sum(c)/len(c) for c in zip(*v)]
print('| channel | measurements | Download | Upload | forwarded down | forwarded up | client waits (ms) |\n|---|---|---|---|---|---|---|')
s={'vendor':[], 'own':[]}
for c in range(1,14):
    if (c,'vendor') not in d or (c,'own') not in d: continue
    a,b=mean_(d[c,'vendor']),mean_(d[c,'own']); s['vendor'].append(a); s['own'].append(b)
    print('| %d | %d/%d | '%(c,len(d[c,'vendor']),len(d[c,'own']))+' | '.join('%.1f / **%.1f**'%z for z in zip(a,b))+' | '+' '.join('%.0f'%float(v) for v in w[c,'vendor'])+' / '+' '.join('%.0f'%float(v) for v in w[c,'own'])+' |')
a,b=mean_(s['vendor']),mean_(s['own']); print('| all | | '+' | '.join('%.1f / **%.1f**'%z for z in zip(a,b))+' | |')

if empty: print('left out, because of client after the switching still no address had:',dict(empty))
