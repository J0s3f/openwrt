# ab_regs.py down|up SEC STEP "NAME|command" "NAME|command" ... : switches between variants during ONE transfer
import socket,sys,time,subprocess,statistics as st,random
w,S,T=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]); V=[a.split('|',1) for a in sys.argv[4:]]
AN=0.35 if T<4 else 1.0
ssh=subprocess.Popen(['bash','router.sh'],stdin=subprocess.PIPE,stdout=subprocess.DEVNULL,text=True,encoding='ascii')
ssh.stdin.reconfigure(newline='\n')
def set_(c): ssh.stdin.write('('+c+') >/dev/null 2>&1\n'); ssh.stdin.flush()
s=socket.socket(); s.settimeout(10); s.bind((('192.168.77.109'),0)); s.connect(('192.168.77.1',5001 if w=='down' else 5002)); s.settimeout(0.1)
R={n:[] for n,_ in V}; z=bytes(32768); set_(V[0][1]); time.sleep(1.5); E=time.time()+S
while time.time()<E:
    f=V[:]; random.shuffle(f)
    for n,c in f:
        set_(c); t=time.time(); b=0
        while (d:=time.time()-t)<T:
            try: k=len(s.recv(262144)) if w=='down' else s.send(z)
            except (TimeoutError,socket.timeout): k=0
            if d>AN: b+=k
        R[n].append(b*8/1e6/(T-AN))
set_(V[0][1]); ssh.stdin.close(); s.close()
for n in R: print('%s %-14s mean %5.1f median %5.1f n=%d errors %.1f'%(w,n,st.mean(R[n]),st.median(R[n]),len(R[n]),st.stdev(R[n])/len(R[n])**.5))
b=V[0][0]
for n in R:
    if n!=b: d=[y-x for x,y in zip(R[b],R[n])]; print('  %s vs %s: %+.1f +- %.1f'%(n,b,st.mean(d),st.stdev(d)/len(d)**.5))
