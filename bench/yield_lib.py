# reads the logs of the ESP32 for airtime.py, stalls.py, yield_len.py
import sys,statistics as st,collections
def load_(f):
    r=[]
    for l in open(f):
        p=l.split()
        if len(p)==8:
            try: r.append((int(p[0]),int(p[1],16),int(p[2],16),int(p[3]),int(p[4],16),int(p[5]),int(p[6]),int(p[7])))
            except ValueError: pass
    return r
