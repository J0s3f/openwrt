# curve2.py IP SEC WARMUP STEP : long download, throughput per step
import socket,sys,time
src,T,V,S=sys.argv[1],*map(float,sys.argv[2:5]); s=socket.socket(); s.settimeout(15); s.bind((src,0)); s.connect(('192.168.77.1',5001))
t0=time.time(); ev=[]
while time.time()-t0<T:
    d=s.recv(262144)
    if not d: break
    ev.append((time.time()-t0,len(d)))
r=lambda a,b: sum(n for t,n in ev if a<=t<b)*8/(b-a)/1e6
print('warmup',' '.join('%.0f'%r(x,x+5) for x in range(0,int(V),5)))
A=[];B=[]
k=0; x=V+1
while x+S<=T+.5: (A,B)[k%2].append(r(x+1,x+S)); x+=S; k+=1
f=lambda L:' '.join('%.1f'%v for v in L)+'  mean %.1f'%(sum(L)/max(len(L),1))
print('A',f(A)); print('B',f(B))
