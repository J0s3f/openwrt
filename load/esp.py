# esp.py CHAN SEC AP CLIENT: listener on ESP_PORT
import os,serial,sys,time
s=serial.Serial(); s.port=os.environ.get('ESP_PORT','COM6'); s.baudrate=115200; s.timeout=2; s.dtr=False; s.rts=False; s.open(); s.reset_input_buffer()
s.write(('\nW %s\n'%' '.join(sys.argv[1:])).encode()); e=time.time()+int(sys.argv[2])+6
while time.time()<e:
    l=s.readline().decode(errors='replace').strip()
    if l and l[0].isdigit(): print('%.1f ESP %s'%(time.time()%100000,l),flush=True)
    elif l=='DONE' : break
s.close()
