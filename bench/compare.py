# compares the register dumps bench/reg/vendor.txt and bench/reg/own.txt
import re
o={}; pend=None; sec=''
for l in open('bench/reg/vendor.txt'):
    if l[0]=='#': sec=l[1:].strip(); continue
    if sec in('rf','mac'):
        m=re.match(r'\[0x0*([0-9A-Fa-f]+)\]:([0-9a-fA-F]{8})',l)
        if not m: continue
        a,v=int(m[1],16),int(m[2],16)
        if sec=='rf':
            if a==0x500 and not v&0x20000: o['RF%d'%(v>>8&0x3f)]=v&255
        else: o['M%04x'%a]=v
    else:
        for n,v in re.findall(r'R(\d+)\[0x..\]:(..)',l): o['BBP%d'%int(n)]=int(v,16)
e={}
for l in open('bench/reg/own.txt'):
    w=l.split()
    if not w or l[0]=='#': continue
    if re.match(r'^[BR]\d+$',w[0]): e[('BBP' if w[0][0]=='B' else 'RF')+w[0][1:]]=int(w[1],16)
    elif w[0].startswith('1018'):
        a=int(w[0],16)-0x10180000
        for i,x in enumerate(w[1:]):
            try: e['M%04x'%(a+4*i)]=int(x)
            except ValueError: pass
print(len(o),len(e))
for p,f in (('RF','%02x'),('BBP','%02x'),('M','%08x')):
    print('==',p); 
    print('  '.join('%s %s>%s'%(k,f%o[k],f%e[k]) for k in sorted(o,key=lambda k:(int(k[len(p):],16) if p=='M' else int(k[len(p):])) if k.startswith(p) else -1) if k.startswith(p) and (p!='M' or k[1].isdigit()) and k in e and o[k]!=e[k]))
