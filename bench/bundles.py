# bundles.py FILE... : length of the client's aggregates (CTS->BA or BA->BA) and progress of the sequence number
import sys,collections
for f in sys.argv[1:]:
    r=[]
    for l in open(f):
        p=l.split()
        if len(p)==8:
            try: r.append((int(p[0]),int(p[1],16),int(p[2],16),int(p[3]),int(p[4],16),int(p[5]),int(p[6]),int(p[7])))
            except ValueError: pass
    a=collections.Counter(); b=collections.Counter(); s=[]; q=None; same=0; m=collections.Counter()
    for i,x in enumerate(r):
        if x[7]==0 and x[1]==0x94:
            if q is not None:
                d=(x[5]-q)%4096
                if d<=128: s.append(d); same+=d==0
            q=x[5]
            y=r[i-1] if i else x
            if y[7]==0 and y[1] in(0xc4,0x94):
                (a if y[1]==0xc4 else b)[(x[0]-y[0])//400*400]+=1
                if y[1]==0x94 and (x[0]-y[0])<4500: m['sequence']+=1
    print('%-14s CTS->BA us:'%f.split('/')[-1][5:-4],' '.join('%d:%d'%k for k in sorted(a.items()) if k[1]>3),'| BA->BA',sum(b.values()),'| seqno. per BA %.1f, same %d%%, >45: %d%%'%(sum(s)/len(s),100*same/len(s),100*sum(x>45 for x in s)/len(s)))
