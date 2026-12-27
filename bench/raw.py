# raw.py PORT : one log of the ESP32 listener client firmware, unchanged
import serial,sys,time
s=serial.Serial(); s.port=sys.argv[1]; s.baudrate=115200; s.timeout=.05; s.dtr=False; s.rts=False; s.open(); time.sleep(1.5); s.reset_input_buffer()
s.write(("S 1 50 02:00:00:00:00:B1 02:00:00:00:00:11\n").encode()); b=b""; t=time.time()
while time.time()-t<95 and b"DONE" not in b: b+=s.read(8192)
sys.stdout.write(b.decode("latin1"))
