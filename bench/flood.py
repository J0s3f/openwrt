# flood.py SEC : UDP from the PC to a closed port of the router
import socket,sys,time
s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.bind(("192.168.1.11",0)); b=bytes(1400); e=time.time()+float(sys.argv[1]); n=0
while time.time()<e:
    for _ in range(10):
        try: s.sendto(b,("192.168.1.1",5998)); n+=1
        except OSError: time.sleep(.01)
    time.sleep(.002)
print("flood",n)
