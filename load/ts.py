# ts.py NAME : puts the time in front of each line
import sys,time
for l in iter(sys.stdin.readline,''): print('%.1f %s %s'%(time.time()%100000,sys.argv[1],l.rstrip()),flush=True)
