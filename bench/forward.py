# forward.py SEC down|up : TCP Ethernet port <-> router (NAT) <-> Wi-Fi, both ends on this computer
import socket,sys,time,threading
E,W='192.168.1.11','192.168.77.109'; S=float(sys.argv[1]); w=sys.argv[2]
def attempt(srv_ip,cli_ip,target,port):
    l=socket.socket(); l.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); l.bind((srv_ip,port)); l.listen(1); l.settimeout(4)
    c=socket.socket(); c.bind((cli_ip,0)); c.settimeout(3)
    try: c.connect((target,port)); a,_=l.accept()
    finally: l.close()
    return a,c   # a on srv_ip, c on cli_ip
def pair():
    f=[]
    for x in ((E,W,'192.168.77.1',6001),(W,E,'192.168.1.1',6003),(E,W,'192.168.77.1',6002),(W,E,'192.168.1.1',6004)):
        try:
            a,c=attempt(*x); return (a,c) if x[0]==E else (c,a)   # (ethernet, wlan)
        except OSError as e: f.append(str(e))
    sys.exit('no connection: '+' / '.join(f))
e,l=pair(); q,z=(e,l) if w=='down' else (l,e)
for s in(q,z): s.settimeout(10)
import os
if os.environ.get('LOS'): open(os.environ['LOS'],'w').close()
until=time.time()+S
def send():
    b=bytes(65536)
    try:
        while time.time()<until: q.send(b)
        q.shutdown(1)
    except OSError: pass
threading.Thread(target=send,daemon=True).start(); n=0; t=time.time()
while True:
    d=z.recv(262144)
    if not d or time.time()-t>S+3: break
    n+=len(d)
print('forwarded %s %.1f Mbit/s'%(w,n*8/(time.time()-t)/1e6))
