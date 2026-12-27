# delay.py SEC [load] : delay in each direction (UDP every 20 ms), with "load" a TCP download from half time on
import socket,struct,sys,time,threading
S=float(sys.argv[1]); last=len(sys.argv)>2; u=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); u.bind(('192.168.77.109',0)); u.settimeout(0.3); L=[]; over=False; B=[0]
def rx():
    while not over:
        try: d=u.recv(64)
        except OSError: continue
        t=time.perf_counter(); a,=struct.unpack('<d',d[:8]); r,=struct.unpack('<Q',d[8:16]); L.append((a,r/1e6,t))
def tcp():
    s=socket.socket(); s.bind(('192.168.77.109',0)); s.connect(('192.168.77.1',5001)); s.settimeout(1)
    while not over:
        try: B[0]+=len(s.recv(262144))
        except OSError: pass
threading.Thread(target=rx,daemon=True).start(); t0=time.perf_counter(); g=0; n=0
while time.perf_counter()-t0<S:
    if last and not g and time.perf_counter()-t0>S/2: threading.Thread(target=tcp,daemon=True).start(); g=time.perf_counter()
    try: u.sendto(struct.pack('<d',time.perf_counter()),('192.168.77.1',5006)); n+=1
    except OSError: pass
    time.sleep(0.02)
time.sleep(0.4); over=True
def med(x,p): x=sorted(x); return x[min(len(x)-1,int(len(x)*p))]*1000 if x else 0
up0=min(r-a for a,r,t in L); dn0=min(t-r for a,r,t in L)
for name,f in (('without load',lambda a:not g or a<g),('with load',lambda a:g and a>=g+1)):
    X=[x for x in L if f(x[0])]
    if X: print('%-9s %4d | there median %.1f 90%% %.1f max %.1f | back median %.1f 90%% %.1f max %.1f ms'%(name,len(X),med([r-a-up0 for a,r,t in X],.5),med([r-a-up0 for a,r,t in X],.9),med([r-a-up0 for a,r,t in X],1),med([t-r-dn0 for a,r,t in X],.5),med([t-r-dn0 for a,r,t in X],.9),med([t-r-dn0 for a,r,t in X],1)))
print('sent',n,'back',len(L),'Download %.1f Mbit/s'%(B[0]*8/1e6/(S/2)) if last else '')
