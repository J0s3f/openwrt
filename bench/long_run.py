# long_run.py IP SEC NAME : long download, counted every second, reconnects if it breaks; one line per minute
import socket,sys,time
src,sec,name=sys.argv[1],int(sys.argv[2]),sys.argv[3]; b=[0]*(sec+1); t0=time.time(); ab=0
while time.time()-t0<sec:
    s=socket.socket(); s.settimeout(4)
    try:
        s.bind((src,0)); s.connect(('192.168.77.1',5001))
        while time.time()-t0<sec:
            d=s.recv(262144)
            if not d: break
            b[min(sec,int(time.time()-t0))]+=len(d)
    except OSError: ab+=1; time.sleep(.5)
    s.close()
m=[x*8/1e6 for x in b[:sec]]; z=[]
for i in range(0,sec,60): q=m[i:i+60]; z.append('%.1f(%d)'%(sum(q)/len(q),sum(x<5 for x in q)))
print('%s %s | mean %.1f | per minute (seconds below 5 Mbit/s): %s | reconnects %d'%(time.strftime('%H:%M:%S'),name,sum(m)/sec,' '.join(z),ab),flush=True)
print('   '+' '.join('%d'%x for x in m))
