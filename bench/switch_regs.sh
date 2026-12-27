#!/bin/bash
# switch_regs.sh DIRECTION(up|curve) SEC_PER_PHASE PAIRS "SET_A" "SET_B" : changes registers during the load
R=$1; T=$2; N=$3; A=$4; B=$5; G=$((T*N*2+2))
for k in 1 2 3 4; do I=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tr -d '\r' | tail -1); case $I in 192.168.77.*) break;; esac; done
{ sed -n "/^lib='/,/^'/p" radio/ab.sh | sed "s/^lib='//; s/^'\$//"; cat <<X
do1 $A; read u x < /proc/uptime; echo "ready"; S=\${u%.*}; S=\$((S+4)); n=0
while [ \$n -lt $((2*N)) ]; do while read u x < /proc/uptime; [ \${u%.*} -lt \$((S+n*$T)) ]; do sleep 0.1 2>/dev/null || sleep 1; done
 [ \$((n%2)) = 0 ] && do1 $A || do1 $B; n=\$((n+1)); done; sleep $T; do1 $A; echo done
X
} > bench/u.sh
timeout $((G+40)) bash router.sh < bench/u.sh > bench/u.out 2>&1 &
for i in $(seq 60); do grep -q ready bench/u.out 2>/dev/null && break; sleep 0.1; done; sleep 2
timeout $((G+20)) python bench/up.py $G u > bench/u.curve; wait; rm -f bench/u.mark
python - $T $N <<'P'
import sys
T,N=int(sys.argv[1]),int(sys.argv[2]); r=[float(x) for x in open('bench/u.curve').read().split('|')[1].split()][2:]
a=[];b=[]
for n in range(2*N): (a if n%2==0 else b).append(sum(r[n*T+1:(n+1)*T])/(T-1))
print('A %.1f |'%(sum(a)/N),' '.join('%.0f'%x for x in a),'   B %.1f |'%(sum(b)/N),' '.join('%.0f'%x for x in b))
P
rm -f bench/u.out
