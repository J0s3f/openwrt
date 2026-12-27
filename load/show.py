# show.py LOG RING TID FROM TO
import sys; sys.path.insert(0,'load')
from declog import load
ev=load(sys.argv[1]); ring,tid,a,b=map(int,sys.argv[2:6]); pid=(1+(tid&1))<<2|ring; sn={}
for i,e in enumerate(ev):
    if e[0]=='F': sn[(e[1],e[6])]=(e[2],e[4])
    if not a<=i<b: continue
    if e[0]=='F' and e[1]==ring and e[4]==tid: print(i,'F sn %d seq %d ampdu %d'%(e[2],e[6],e[5]))
    elif e[0]=='S' and e[4]>>1&15==pid: v=e[4]; print(i,'      S t %d agg %d ok %d rate %04x'%(e[3],v>>6&1,v>>5&1,v>>16))
    elif e[0]=='B' and e[2]==tid: print(i,'   BA ssn %d last %d bm %016x t %d'%(e[3],(e[3]+e[4].bit_length()-1)&4095,e[4],e[5]))
    elif e[0]=='R' and e[1]==ring and sn.get((ring,e[2]),(0,9))[1]==tid: print(i,'            R sn %d seq %d ok %d'%(sn[(ring,e[2])][0],e[2],e[3]>>5&1))
