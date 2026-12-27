# samples per function and per module
import sys,subprocess,bisect,collections,glob,os
pre,mods,smap=sys.argv[1:4]; kos=dict((os.path.basename(f)[:-3].replace('-','_'),f) for d in sys.argv[4:] for f in glob.glob(d+'/**/*.ko',recursive=True) if "ipkg-" not in f)
sy=[]
for l in open(smap):
    a,t,n=l.split()
    if t in 'tTwW': sy.append((int(a,16),n))
for l in open(mods):
    f=l.split(); base=int(f[5],16)
    if base and f[0] in kos:
        for x in subprocess.run([pre+'nm',kos[f[0]]],capture_output=True,text=True).stdout.splitlines():
            p=x.split()
            if len(p)==3 and p[1] in 'tT' and not p[2].startswith('$'): sy.append((base+int(p[0],16),f[0]+':'+p[2]))
sy.sort(); ad=[a for a,_ in sy]
def f(x):
    i=bisect.bisect(ad,x)-1; return sy[i][1] if i>=0 else hex(x)
c=collections.Counter(); g=collections.Counter(); th=collections.Counter(); n=0
for l in sys.stdin:
    p=l.split(None,2); s=f(int(p[0],16)); c[s]+=1; g[s+' < '+f(int(p[1],16))]+=1; th[p[2].strip() if len(p)>2 else '']+=1; n+=1
print(n,'samples;',', '.join('%s %.0f%%'%(k,v*100/n) for k,v in th.most_common(6)))
for k,v in c.most_common(70): print('%5.1f%% %s'%(v*100/n,k))
m=collections.Counter()
for k,v in c.items(): m[k.split(':')[0] if ':' in k else 'kernel']+=v
print('-- modules',', '.join('%s %.1f%%'%(k,v*100/n) for k,v in m.most_common(12)))
print('-- callers'); 
for k,v in g.most_common(45): print('%5.1f%% %s'%(v*100/n,k))
