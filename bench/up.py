# up.py SEC NAME : upload, Mbit/s every second
import socket,sys,time
s=socket.socket(); s.settimeout(10); s.bind(('192.168.77.109',0)); s.connect(('192.168.77.1',5002)); b=bytes(32768); S=int(sys.argv[1]); t=time.time(); r=[0]*(S+1)
while time.time()-t<S: r[int(time.time()-t)]+=s.send(b)
r=[x*8/1e6 for x in r[:S]]; print(time.strftime('%T'),sys.argv[2],'mean %.1f |'%(sum(r)/S),' '.join('%.0f'%x for x in r),flush=True)
