# varm.py FILE... : CPU time per Mbit/s for each variant from the output of v24.sh, p3.sh
import re,sys,collections
d=collections.defaultdict(list); v=''
for f in sys.argv[1:]:
    for l in open(f,encoding='utf-8'):
        if l.startswith('=='): v=l.split()[2]; d[v,'down'].append([]); d[v,'up'].append([]); continue
        m=re.match(r'(down|up) Mbit/s tx (\S+) rx (\S+)\s+free (-?\d+)%',l)
        if m: d[v,m[1]][-1].append((float(m[2] if m[1]=='down' else m[3]),100-int(m[4])))
for k,b in sorted(d.items(),key=lambda x:(x[0][1],x[0][0])):
    x=[a for c in b for a in c]
    if x: print('%-10s %-4s n=%d mean %.1f  CPU/Mbit %.2f  blocks: %s'%(*k,len(x),sum(a[0] for a in x)/len(x),sum(a[1] for a in x)/sum(a[0] for a in x),' | '.join(' '.join('%.0f'%a[0] for a in c) for c in b)))
