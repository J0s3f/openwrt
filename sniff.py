# sniff.py : captures frames on the Ethernet adapter of the PC through Npcap
import ctypes as C, os, socket, struct, sys, time
os.add_dll_directory(r'C:\Windows\System32\Npcap'); p=C.CDLL(r'C:\Windows\System32\Npcap\wpcap.dll')
class A(C.Structure): pass
A._fields_=[('next',C.POINTER(A)),('name',C.c_char_p),('desc',C.c_char_p),('addr',C.c_void_p),('flags',C.c_uint)]
class H(C.Structure): _fields_=[('s',C.c_long),('u',C.c_long),('cap',C.c_uint),('len',C.c_uint)]
p.pcap_open_live.restype=C.c_void_p; e=C.create_string_buffer(256); l=C.POINTER(A)()
if p.pcap_findalldevs(C.byref(l),e): sys.exit(e.value)
n=None; d=l
while d:
    if b'AX88179' in (d.contents.desc or b''): n=d.contents.name
    d=d.contents.next
print('Adapter',n)
h=p.pcap_open_live(n,200,1,100,e)
if not h: sys.exit(e.value)
h=C.c_void_p(h); hd=C.POINTER(H)(); dt=C.POINTER(C.c_ubyte)(); t0=time.time(); secs=float(sys.argv[1]); seen={}
m=lambda b:b.hex(':'); ip=lambda b:'.'.join(map(str,b))
while time.time()-t0<secs:
    if p.pcap_next_ex(h,C.byref(hd),C.byref(dt))!=1: continue
    b=bytes(dt[:hd.contents.cap]); et=b[12:14].hex()
    if et=='0806': x=f'ARP op{b[21]} {ip(b[28:32])} ({m(b[22:28])}) -> {ip(b[38:42])} ({m(b[32:38])})'
    elif et=='0800':
        q=14+(b[14]&15)*4; x=f'IP {ip(b[26:30])} -> {ip(b[30:34])} proto{b[23]}'
        if b[23]==17: x+=f' UDP {struct.unpack(">HH",b[q:q+4])} {b[q+8:q+32]}'
    else: x=f'type {et} {b[14:40].hex()}'
    k=f'{m(b[6:12])} > {m(b[:6])} {x}'
    if k not in seen: print(f'{time.time()-t0:5.2f} {k} len{hd.contents.len}')
    seen[k]=seen.get(k,0)+1
print('sum:'); [print(v,'x',k[:110]) for k,v in seen.items() if v>1]
