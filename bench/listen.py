# evaluates bench/listen.txt of listen.sh, per second
import sys
B={}; sig={}
for l in open('bench/listen.txt',errors='replace'):
    p=l.split()
    if l.startswith('SIG'): sig[int(p[1])]=p[2:]
    elif len(p)==9 and all(x.isdigit() for x in p):
        s=int(p[0])//1000; B.setdefault(s,[0]*8); B[s]=[a+int(b) for a,b in zip(B[s],p[1:])]
    elif 'Signal' in l: print(l.strip())
print('  s Beacons APdata APack | client data Ack | others | dBm Beacon APdata client')
for s in sorted(B): b=B[s]; print('%3d %4d %5d %5d | %5d %5d | %5d | %s'%(s,b[0],b[1],b[3],b[4],b[6],b[7],' '.join(sig.get(s,[]))))
