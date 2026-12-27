#!/bin/bash
# loss.sh COUNT : 10 s upload, counters on the way chip -> CPU before/after
z() { cat <<'X' | timeout 12 bash router.sh
M=/proc/inicmeas; echo "r 1f000010 9" > $M; f="$(cat $M)"; echo "r 10181700 3" > $M; o="$(cat $M)"
W=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}')
echo "FW $f"; echo "MAC $o"; echo "DBG $(cat /sys/module/rt2800eth/parameters/dbg | tr , ' ')"
echo "ETH $(cd /sys/class/net/eth0/statistics; cat rx_packets rx_dropped rx_errors rx_missed_errors rx_over_errors rx_fifo_errors | tr '\n' ' ')"
echo "MIB $(swconfig dev switch0 port 7 get mib | tr -s ' ' | grep -iE 'drop|pause|discard|fcs|error' | tr '\n' ';' )"
echo "MIB6 $(swconfig dev switch0 port 6 get mib | tr -s ' ' | grep -iE 'drop|pause|discard|fcs|error' | tr '\n' ';' )"
echo "STA $(iw dev $W station dump | awk '/rx packets/{print $3} /rx drop/{print $4} /rx dup/{print $3}' | tr '\n' ' ')"
X
}
for i in $(seq $1); do z > bench/v1; echo "== $(date +%T) $(python speed.py 192.168.77.109 10 up)"; z > bench/v2; python - <<'P'
import re
a=open('bench/v1').read().splitlines(); b=open('bench/v2').read().splitlines()
N={'FW':'TX RX TXDROP RXDROP RXBAD PARTIAL STATUS MAXLOOP STAFULL'.split(),'DBG':'part_missing no_entry rx dbg3 dbg4 dbg5 max_poll on'.split(),'ETH':'rx dropped err missed over fifo'.split(),'STA':'rx drop'.split()}
for x,y in zip(a,b):
    k=x.split(' ')[0]
    if k in N:
        p=[int(v,0) if v.startswith('0x') or v.isdigit() else 0 for v in x.split()[1:]]; q=[int(v,0) if v.startswith('0x') or v.isdigit() else 0 for v in y.split()[1:]]
        print(k,' '.join('%s=%d'%(n,(d-c)) for n,c,d in zip(N[k],p,q)))
    elif k=='MAC': v=[int(t) for t in y.split()[1:]]; print('MAC overflow',v[2]>>16 if len(v)>2 else v)
    else:
        A=dict(t.split(':') for t in x.split(' ',1)[1].split(';') if t.count(':')==1); B=dict(t.split(':') for t in y.split(' ',1)[1].split(';') if t.count(':')==1)
        print(k,{t.strip():int(B[t])-int(A.get(t,0)) for t in B if B[t].strip().isdigit() and int(B[t])!=int(A.get(t,0))})
P
done
