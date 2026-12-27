# throughput over Wi-Fi: speed.py SOURCE-IP SECONDS [up|down]
import socket,sys,time,threading
src,sec=sys.argv[1],float(sys.argv[2]); H='192.168.77.1'
def con(p):
    s=socket.socket(); s.settimeout(10); s.bind((src,0)); s.connect((H,p)); return s
def down():
    s=con(5001); t=time.time(); n=0
    while time.time()-t<sec: 
        d=s.recv(262144)
        if not d: break
        n+=len(d)
    s.close(); return n*8/(time.time()-t)/1e6
def up():
    s=con(5002); t=time.time(); n=0; b=bytes(65536)
    while time.time()-t<sec: n+=s.send(b)
    s.shutdown(1); s.close(); return n*8/(time.time()-t)/1e6
w=sys.argv[3] if len(sys.argv)>3 else 'both'
if w!='up': print('Download %.1f Mbit/s'%down(),flush=True)
if w!='down': print('Upload   %.1f Mbit/s'%up(),flush=True)
