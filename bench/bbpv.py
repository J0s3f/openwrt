# bbpv.py VENDOR... -- OWN... : baseband registers of all dumps side by side, only where the firmwares differ
import sys,re
i=sys.argv.index('--'); O,E=sys.argv[1:i],sys.argv[i+1:]
def o(f):
    s='';d={}
    for l in open(f,errors='ignore'):
        if l[0]=='#': s=l.strip(); continue
        if s=='#bbp':
            for a,v in re.findall(r'R\d+\[0x([0-9A-F]+)\]:([0-9A-F]+)',l): d[int(a,16)]=int(v,16)
    return d
def e(f): return {int(m[1]):int(m[2],16) for l in open(f) for m in [re.match(r'B(\d+) ([0-9a-f]+)',l)] if m}
A=[o(f) for f in O]; B=[e(f) for f in E]; print('vendor',[len(x) for x in A],'own',[len(x) for x in B])
for r in range(256):
    a=[x.get(r) for x in A]; b=[x.get(r) for x in B]
    if None in a or None in b: continue
    if set(a)!=set(b): print('R%-3d vendor %s | own %s'%(r,' '.join('%02x'%x for x in a),' '.join('%02x'%x for x in b)))
