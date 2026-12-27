# regcompare.py VENDOR OWN : registers of both firmwares side by side
import re,sys
o={};sec='';last=None
for l in open(sys.argv[1]):
    if l[0]=='#': sec=l.strip()[1:]; last=None; continue
    m=re.match(r'\[0x([0-9a-fA-F]+)\]:([0-9a-fA-F]+)',l.strip())
    if not m: continue
    a,v=int(m[1],16),int(m[2],16)
    if sec=='rf':
        if v>>16==2: last=v>>8&255
        elif last is not None: o['R%d'%last]=v&255; last=None
    elif sec=='bbp':
        if v>>16: last=v>>8&255
        elif last is not None: o['B%d'%last]=v&255; last=None
    else: o['M%04x'%a]=v
e={}
for l in open(sys.argv[2]):
    p=l.split()
    if not p or l[0]=='#': continue
    if p[0][0] in 'BR': e[p[0]]=int(p[1],16)
    else:
        for i,x in enumerate(p[1:]): e['M%04x'%((int(p[0],16)+4*i)&0xffff)]=int(x)
k=[x for x in o if x in e and o[x]!=e[x]]
print(len(o),len(e),'common',len([x for x in o if x in e]))
for x in sorted(k,key=lambda s:(s[0],int(s[1:],16 if s[0]=='M' else 10))): print(x,'vendor %x own %x'%(o[x],e[x]))
