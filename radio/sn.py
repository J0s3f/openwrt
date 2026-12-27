# sn.py FILE : frames per second from a log of the ESP32
import sys
R=[list(map(int,l.split())) for l in open(sys.argv[1]) if l[:1].isdigit() and len(l.split())==9]
print([l.strip() for l in open(sys.argv[1]) if 'Signal' in l])
print('sec  Beacons | AP: data (of these retries) acks | Client: data (retries) acks | others')
for s in range(0,len(R),40):
    b=R[s:s+40]; t=[sum(x[i] for x in b) for i in range(1,9)]
    if t[1]+t[3]+t[4]+t[6]>0: print('%3d  %5d   | %5d (%4d) %5d | %5d (%4d) %5d | %5d'%(s//40,t[0],t[1],t[2],t[3],t[4],t[5],t[6],t[7]))
