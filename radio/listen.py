# listen.py PORT COUNT : listens for 57 s several times, prints "time beacon data client" (dBm) every second
import serial,sys,time
s=serial.Serial(); s.port=sys.argv[1]; s.baudrate=115200; s.timeout=.05; s.dtr=False; s.rts=False; s.open(); time.sleep(1.5)
for n in range(int(sys.argv[2])):
    s.reset_input_buffer(); s.write(("S 1 57 02:00:00:00:00:B1 %s\n"%sys.argv[3]).encode()); b=b""; t0=None; t=time.time()
    while time.time()-t<100 and b"DONE" not in b:
        b+=s.read(4096)
        if t0 is None and b"SNIFF start" in b: t0=time.time()
    for l in b.decode("latin1").split("\n"):
        if l.startswith("SIG "): p=l.split(); print(int(t0+int(p[1])),*p[2:],flush=True)
