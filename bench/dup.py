# dup.py TIME reg=val,reg=val ... : 6 s upload with each set of registers, prints share of duplicates and speed; then the old values again
import subprocess,sys,time,socket,struct
O=['ssh','-o','BatchMode=yes','-o','PreferredAuthentications=none','-o','UserKnownHostsFile=known_hosts','-o','LogLevel=ERROR','-o','ConnectTimeout=8','root@192.168.1.1']
def sh(c): return subprocess.run(O+[c],capture_output=True,timeout=40).stdout
D='/sys/module/rt2800eth/parameters/dbg'; IP='192.168.77.109'
def rd(a): return sh('echo "r %s 1" > /proc/inicmeas; cat /proc/inicmeas'%a).decode().split()[0]
def run(sec):
    s=socket.socket(); s.settimeout(10); s.bind((IP,0)); s.connect(('192.168.77.1',5002)); b=bytes(65536)
    p=subprocess.Popen(O+['sleep 1; echo 0,0,0,0,0,0,0,1 > %s; sleep %d; echo 0,0,0,0,0,0,0,2 > %s'%(D,sec-2,D)]); t=time.time(); n=0
    while time.time()-t<sec: n+=s.send(b)
    s.close(); p.wait(); d=sh('cat /sys/kernel/debug/r28e/log; echo 0,0,0,0,0,0,0,0 > %s'%D); q=[]
    for i in range(0,len(d)-23,24):
        us=struct.unpack_from('<I',d,i)[0]; fc,sq,w0,w1,w2,w3=struct.unpack_from('<HHIIII',d,i+4)
        if us and (fc&0xfc)==0x88: q.append((us,sq>>4))
    seen={}; dup=0
    for us,x in q: dup+= x in seen and us-seen[x]<500000; seen[x]=us
    return n*8/(time.time()-t)/1e6, 100*dup/max(1,len(q)), len(q)
if __name__=='__main__':
    for e in sys.argv[1:]:
        old=[]
        if '=' in e:
            for x in e.split(','):
                a,v=x.split('='); old.append((a,rd(a))); sh('echo "w %s %s" > /proc/inicmeas'%(a,v))
        try: r=run(6); print(time.strftime('%T'),'%-34s %5.1f Mbit/s  double %4.1f %%  (%d frames)'%((e,)+r),flush=True)
        except OSError as x: print(e,'Abbruch',x,flush=True)
        for a,v in old: sh('echo "w %s %s" > /proc/inicmeas'%(a,v))
