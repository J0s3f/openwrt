# curve.py IP SEC : long download, speed every 5 s
import socket,sys,time
src,sec=sys.argv[1],float(sys.argv[2]); s=socket.socket(); s.settimeout(15); s.bind((src,0)); s.connect(('192.168.77.1',5001))
t0=t=time.time(); n=g=0; r=[]
while t-t0<sec:
    try: d=s.recv(262144)
    except socket.timeout: r.append('pause>15s'); break
    if not d: r.append('end'); break
    n+=len(d); g+=len(d); x=time.time()
    if x-t>=5: r.append('%.1f'%(n*8/(x-t)/1e6)); n=0; t=x
print('mean %.1f |'%(g*8/(time.time()-t0)/1e6),' '.join(r))
