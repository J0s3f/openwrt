# like espcmd.py, but reads the commands from stdin (one session, no restart of the ESP32)
import serial,sys,time
s=serial.Serial(); s.port=sys.argv[1]; s.baudrate=115200; s.timeout=.1; s.dtr=False; s.rts=False; s.open(); time.sleep(1.5)
while True:
    c=sys.stdin.readline()
    if not c: break
    c=c.strip(); s.reset_input_buffer(); s.write((c+"\n").encode()); t=time.time(); b=b""
    while time.time()-t<30 and b"DONE" not in b: b+=s.read(4096)
    print("> "+c+" | "+" | ".join(l for l in b.decode("latin1").replace("DONE","").split("\n") if l.strip() and not l.startswith("I (") and "INICP" not in l).replace("\r",""),flush=True); print("#",flush=True)
