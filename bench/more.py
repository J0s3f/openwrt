# more.py N SEC up|down [TARGET] : N TCP connections at once to the router (5002 up, 5001 down)
import socket,sys,threading,time
n,t,r=int(sys.argv[1]),float(sys.argv[2]),sys.argv[3]; b=[0]*n; ende=time.time()+t+1
def f(i):
    s=socket.socket(); s.settimeout(8); s.bind(('192.168.77.109',0)); s.connect(('192.168.77.1',5002 if r=='up' else 5001)); d=b'x'*65536
    while time.time()<ende:
        try: k=s.send(d) if r=='up' else len(s.recv(262144))
        except OSError: break
        b[i]+=k
    s.close()
T=[threading.Thread(target=f,args=(i,),daemon=True) for i in range(n)]; [x.start() for x in T]
time.sleep(1); a=sum(b); t0=time.time(); time.sleep(t-0.2); c=sum(b); print('%d connections %s %.1f Mbit/s'%(n,r,(c-a)*8/1e6/(time.time()-t0)))
