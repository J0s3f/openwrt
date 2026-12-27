# udp.py IP KBIT MS : UDP stream from the router, loss and gaps
import socket,sys,time,struct,threading
src,kb,ms=sys.argv[1],int(sys.argv[2]),int(sys.argv[3])
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.setsockopt(socket.SOL_SOCKET,socket.SO_RCVBUF,4<<20); s.bind((src,0)); s.settimeout(3)
s.sendto(b'1472 %d %d'%(ms,kb),('192.168.77.1',5003)); n=0; tot=0; t1=0; stop=[0]
def tick():
    k=0
    while not stop[0]:
        try: s.sendto(b'x'*200,('192.168.77.1',5003))
        except OSError: pass
        k+=1; time.sleep(.002)
if len(sys.argv)>4: time.sleep(.05); threading.Thread(target=tick,daemon=True).start()
last=-1; runs=[]; t0=None
try:
    while 1:
        d=s.recv(2048); i,=struct.unpack('<I',d[:4])
        if i==0xffffffff: tot=struct.unpack('<I',d[4:8])[0]; break
        t0=t0 or time.time(); t1=time.time(); n+=1
        if i>last+1: runs.append(i-last-1)
        last=max(last,i)
except socket.timeout: pass
b=[sum(1 for r in runs if lo<=r<hi) for lo,hi in ((1,2),(2,8),(8,32),(32,10**9))]
print('UDP target %.0f: sent %d, received %d (%.1f%% loss), %.1f Mbit/s, gaps 1:%d 2-7:%d 8-31:%d >=32:%d'%((kb/1000),tot,n,100*(1-n/max(tot,1)),n*1472*8/max(t1-(t0 or 0),.1)/1e6,*b))
