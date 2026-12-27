# samples per function with the callers included
import sys,re,subprocess,glob,os,bisect,collections
nm,mods,smap,ldir,mdir=sys.argv[1:6]
S=[]
for l in open(smap):
    a,t,n=l.split()
    if t in 'tTwW': S.append((int(a,16),n,''))
R=[(min(a for a,m,_ in S if m=='_stext'),[a for a,m,_ in S if m=='_etext'][0])]
ko={}
for d in (mdir,ldir):
    for r,_,fs in os.walk(d):
        for f in fs:
            if f.endswith('.ko'): ko.setdefault(f[:-3].replace('-','_'),os.path.join(r,f))
sec=collections.defaultdict(dict)
missing=[]
for l in open(mods):
    x=l.split(); n,sz,b=x[0],int(x[1]),int(x[5],16); R.append((b,b+sz))
    k=ko.get(n)
    if not k: missing.append(n); S.append((b,'?',n)); continue
    syms=[]
    for z in subprocess.run([nm,'-n',k],capture_output=True,text=True).stdout.splitlines():
        p=z.split()
        if len(p)==3 and p[1] in 'tT': syms.append((int(p[0],16),p[2]))
    S.append((b,'.',n))
    for a,m in syms: S.append((b+a,m,n))
S.sort(key=lambda x:x[0]); A=[s[0] for s in S]
ok=lambda x:any(a<=x<b for a,b in R)
def f(x): s=S[bisect.bisect_right(A,x)-1]; return (s[2],s[1].split('.')[0] or s[1])
n=0; leaf=collections.Counter(); mod=collections.Counter(); inc=collections.Counter()
for l in sys.stdin:
    p=[int(x,16) for x in l.split()]
    if not p: continue
    n+=1; s=[f(x) for x in p if ok(x)]
    if not s: leaf[('user','')]+=1; mod['user']+=1; continue
    leaf[s[0]]+=1; mod[s[0][0] or 'kernel']+=1
    for q in set(s): inc[q]+=1
print(n,'samples; without symbols:',' '.join(missing))
print('per module:',', '.join('%s %.1f'%(k,v*100/n) for k,v in mod.most_common(25)))
print('LEAF'); print('; '.join('%s%s %.1f'%(k[0]+':' if k[0] else '',k[1],v*100/n) for k,v in leaf.most_common(70)))
print('INCLUSIVE (estimate)'); print('; '.join('%s%s %.1f'%(k[0]+':' if k[0] else '',k[1],v*100/n) for k,v in inc.most_common(110)))
