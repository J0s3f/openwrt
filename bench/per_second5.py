# per_second.py SEC up|down : throughput every second
import socket,sys,time
S=int(sys.argv[1]); w=sys.argv[2]; s=socket.socket(); s.settimeout(15); s.bind(('192.168.77.109',0)); s.connect(('192.168.77.1',5005 if w=='down' else 5002)); s.settimeout(0.2)
t=time.time(); b=[0]*(S+1); z=bytes(32768)
while time.time()-t<S:
    try: n=len(s.recv(262144)) if w=='down' else s.send(z)
    except (TimeoutError,socket.timeout): n=0
    b[min(S,int(time.time()-t))]+=n
print(w,' '.join('%.0f'%(x*8/1e6) for x in b[:S]))
