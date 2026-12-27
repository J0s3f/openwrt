# many.py SEC N... : upload with N connections at once, in turns
import socket,sys,time,threading
S=float(sys.argv[1])
def run(n):
    c=[0]*n
    def f(i):
        s=socket.socket(); s.settimeout(10); s.bind(('192.168.77.109',0)); s.connect(('192.168.77.1',5002)); b=bytes(65536); t=time.time()
        while time.time()-t<S: c[i]+=s.send(b)
        s.close()
    T=[threading.Thread(target=f,args=(i,)) for i in range(n)]; [t.start() for t in T]; [t.join() for t in T]; return sum(c)*8/S/1e6
r={}
for k in range(int(sys.argv[2])):
    for n in map(int,sys.argv[3:]): r.setdefault(n,[]).append(run(n)); time.sleep(3)
for n,v in r.items(): print(n,'conn.: %.1f |'%(sum(v)/len(v)),' '.join('%.0f'%x for x in v))
