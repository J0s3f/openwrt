# udp.py SEC : UDP as fast as possible to a closed port
import socket,sys,time
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.bind(('192.168.77.109',0)); s.setsockopt(socket.SOL_SOCKET,socket.SO_SNDBUF,4<<20)
b=bytes(1472); t=time.time(); n=0; S=float(sys.argv[1])
while time.time()-t<S:
    for _ in range(20):
        try: s.sendto(b,('192.168.77.1',5999)); n+=1
        except OSError: time.sleep(.001)
print('offered %.0f'%(n*1472*8/S/1e6),end=' ')
