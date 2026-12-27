# espcmd.py PORT TIMEOUT COMMAND... : sends commands to the test firmware, reads until DONE
import serial,sys,time
s=serial.Serial(); s.port=sys.argv[1]; s.baudrate=115200; s.timeout=.2; s.dtr=False; s.rts=False; s.open(); time.sleep(.3); s.reset_input_buffer()
for c in sys.argv[3:]:
    s.write((c+"\n").encode()); t=time.time(); b=b""
    while time.time()-t<float(sys.argv[2]) and b"DONE" not in b: b+=s.read(4096)
    print("> "+c); print(b.decode("latin1").replace("DONE","").strip(),flush=True)
