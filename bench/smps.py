# smps.py PCAP : spatial multiplexing power save that the client announces
import struct,sys,collections
d=open(sys.argv[1],'rb').read(); o=24; t0=None
N=('off (both antennas)','static (1 antenna)','?','dynamic (1 antenna, RTS wakes 2.)')
while o+16<=len(d):
    s,u,c,l=struct.unpack_from('<IIII',d,o); p=d[o+16:o+16+c]; o+=16+c; t=s+u/1e6; t0=t0 or t
    i=p.find(b'\x88\xb5')
    if i<0 or p[i+3]!=0x11: continue
    f=p[i+0x22:]
    if f[0]==0xd0:
        b=f[24:]; b2=b
        print('%.2f s'%(t-t0),b[:8].hex(), 'SMPS '+N[b[2]&3] if b[:2]==b'\x07\x01' else '')
