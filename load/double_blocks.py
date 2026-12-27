# a block of 128 bytes that is there twice in a row: fetch error of fwstat (same request number twice)
import sys
for f in sys.argv[1:]:
    d=open(f,'rb').read(); print(f,'double blocks:',[i for i in range(128,len(d)-127,128) if d[i:i+128]==d[i-128:i]])
