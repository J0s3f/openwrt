# reads the log of a firmware built with fwlog.py: frames, results, block acks
import sys,struct,collections
def load(fn):
    d=open(fn,'rb').read(); w=struct.unpack('<%dI'%(len(d)//4),d); n=min(w[0],(len(w)-2)//2)
    ev=[]; i=0
    while i<n:
        a,b=w[2+2*i],w[3+2*i]; i+=1
        if a>>31: ev.append(('F',a>>29&3,a>>16&0xfff,a>>8&255,a>>4&15,a&1,b>>16,b>>8&255,b>>7&1,b>>1&15,b))
        elif a>>24==0x14: ev.append(('R',a>>16&3,a&0xffff,b))
        elif a>>24==0x12: pass
        elif a>>28==1:
            a2,b2=w[2+2*i],w[3+2*i]
            ev.append(('B',a>>12&255,a>>20&15,a&0xfff,b|b2<<32,a2&0xffff))
        elif a>>31==0: ev.append(('S',a>>29&3,a>>16&0xfff,a&0xffff,b))
    return ev
if __name__=='__main__':
    ev=load(sys.argv[1]); s=int(sys.argv[2]); 
    for e in ev[s:s+int(sys.argv[3])]:
        if e[0]=='F': print('F ring %d sn %d fc %02x tid %d ampdu %d seq %d wcid %d ack %d pid %x'%e[1:10])
        elif e[0]=='S': v=e[4]; print('      S ring %d ext %03x t %d  wcid %d agg %d ok %d pid %x rate %04x'%(e[1],e[2],e[3],v>>8&255,v>>6&1,v>>5&1,v>>1&15,v>>16))
        elif e[0]=='B': print('   BA wcid %d tid %d ssn %d bm %016x t %d'%e[1:])
        else: print('            R ring %d seq %d ok %d valid %d'%(e[1],e[2],e[3]>>5&1,e[3]&1))
