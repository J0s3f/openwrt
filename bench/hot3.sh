#!/bin/bash
# hot3.sh WARMUP STEP ROUNDS "NAME|command" ... : long download, the router switches through the variants
. bench/sets.sh; V=$1; S=$2; N=$3; shift 3; K=$#; T=$((V+K*S*N+2))
{ sed -n "/^lib='/,/^'/p" radio/ab.sh | sed "s/^lib='//; s/^'\$//"
cat <<'X'
vco() { t=$(g 10181328); s 10181328 $(printf %x $((t&0xfcfffff0))); rw 3 98; s 10181328 $(printf %x $((t|0xa))); }
W=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}')
sta1() { iw dev $W station dump | awk '/tx packets/{p=$3} /tx retries/{r=$3} /tx failed/{f=$3} /signal:/{s=$2} /tx bitrate/{t=$3} END{print p+0,r+0,f+0,s+0,t+0}'; }
X
echo "norm() { do1 $PA M1334=80606 B77=59 B73=13 B105=34 B106=05 R31=50 R24=8b M1344=1093107 M134c=47d00407 B84=99 B113=00 B114=03 B115=25 B116=04 B117=25; iw dev \$W set bitrates; }; norm; sleep $V"
for i in $(seq $N); do for v in "$@"; do echo "${v#*|}; sleep 1; a=\"\$(sta1)\"; sleep $((S-1)); echo '${v%%|*}' \$a \$(sta1)"; done; done; echo norm; } > bench/hot_router.sh
timeout $((T+20)) bash router.sh < bench/hot_router.sh > bench/hot_r.txt 2>bench/hot_err.txt &
timeout $((T+15)) python - $IP $T $V $S $K "$@" <<'P'
import socket,sys,time
src,T,V,S=sys.argv[1],*map(float,sys.argv[2:5]); K=int(sys.argv[5]); names=[x.split('|')[0] for x in sys.argv[6:]]
s=socket.socket(); s.settimeout(15); s.bind((src,0)); s.connect(('192.168.77.1',5001)); t0=time.time(); ev=[]
while time.time()-t0<T:
    try: d=s.recv(262144)
    except OSError as e: print(e); break
    if not d: break
    ev.append((time.time()-t0,len(d)))
r=lambda a,b: sum(n for t,n in ev if a<=t<b)*8/(b-a)/1e6
print('warmup',' '.join('%.0f'%r(x,x+4) for x in range(0,int(V)-3,4)))
for k,n in enumerate(names):
    L=[r(V+j*S*1.0+1.7,V+(j+1)*S+.5) for j in range(k,int((T-V-1)//S),K)]; print('%-10s %s  mean %.1f'%(n,' '.join('%.1f'%v for v in L),sum(L)/max(1,len(L))))
P
wait
awk '{n=$7-$2; if(n>0) printf "%-10s frames %d retries %.2f lost %d Signal %s rate %s\n",$1,n,($8-$3)/n,$9-$4,$10,$11; else print $1,"connected again"}' bench/hot_r.txt; head -3 bench/hot_err.txt
