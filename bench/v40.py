# compares two register dumps at 40 MHz
import re
def rf(f):
    t=open(f,encoding='latin1').read(); d={}
    s=t.split('#mac')[0]; last=None
    for m in re.finditer(r'\[0x0*500\]:([0-9a-fA-F]{8})',s):
        v=int(m[1],16); r=v>>8&0x3f
        d.setdefault(r,[]).append(v)
    out={r:'%02x'%(v[-1]&255) for r,v in d.items()}
    mac={m[1].lower():m[2].lower() for m in re.finditer(r'\[0x0000([0-9a-fA-F]{4})\]:([0-9a-fA-F]{8})',t.split('#mac')[1])}
    bbp={int(m[1]):m[2].lower() for m in re.finditer(r'R(\d+)\[0x[0-9A-F]+\]:([0-9A-F]{2})',t.split('#bbp')[1])}
    return out,mac,bbp
a,b=rf('bench/reg/vendor.txt'),rf('bench/reg/vendor40.txt')
for n,x,y in zip(('RF','MAC','BBP'),a,b): print(n,' '.join(f'{k}:{x[k]}>{y[k]}' for k in sorted(x) if k in y and x[k]!=y[k]))
print('RF40 24,30,31:',b[0].get(24),b[0].get(30),b[0].get(31),' BBP40 3,4,105:',b[2].get(3),b[2].get(4),b[2].get(105))
