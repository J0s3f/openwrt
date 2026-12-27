#!/bin/bash
# series2.sh OUTPUT condition... : 15 s at rest and 42 s of load per condition; counted from second 14 on
. bench/sets.sh; O=$1; shift
BB="B84=19 B105=35 B106=46 B113=0d B114=64 B115=34 B116=67 B117=37"
BA="M1334=80606 B77=59 B73=13 B105=34 B106=05 R31=50 R24=8b M1344=1093107 M134c=47d00407 B84=99 B113=00 B114=03 B115=25 B116=04 B117=25"
for c in "$@"; do
 W="$PA $BA"; I=0
 case $c in *loud*) W="$W $PN";; esac; case $c in *bbp*) W="$W $BB";; esac; case $c in *vco*) I=${c##*vco};; esac
 for k in 1 2 3 4; do A=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tr -d '\r' | tail -1); case $A in 192.168.77.*) break;; esac; sleep 3; done
 { sed -n "/^lib='/,/^'/p" radio/ab.sh | sed "s/^lib='//; s/^'\$//"; cat <<X
vco() { t=\$(g 10181328); s 10181328 \$(printf %x \$((t&0xfcfffff0))); rw 3 98; s 10181328 \$(printf %x \$((t|0xa))); }
W=\$(iw dev | awk '/Interface/{i=\$2} /OPEN/{print i}'); st() { iw dev \$W station dump | awk '/tx packets/{p=\$3} /tx failed/{f=\$3} END{print p+0,f+0}'; }
do1 $W; sleep 15; a=""; n=0; while [ \$n -lt 41 ]; do [ \$n = 14 ] && a="\$(st)"; [ $I -gt 0 ] && [ \$((n % ($I>0?$I:1))) = 0 ] && vco; sleep 1; n=\$((n+1)); done; echo "\$a \$(st) \$(chk B49 M1314 B114)"
X
 } > bench/r2.sh
 timeout 70 bash router.sh < bench/r2.sh > bench/r2.out 2>bench/r2.err & 
 sleep 16; K=$(timeout 62 python bench/curve.py $IP 42 2>&1 | tail -1); wait
 python - "$c" "$K" "$(cat bench/r2.out)" <<'P' | tee -a $O
import sys,re
c,k,r=sys.argv[1:]; v=re.findall(r'[\d.]+|pause\S*',k.split('|')[-1]); w=[float(x) for x in v if re.fullmatch(r'[\d.]+',x)]; warm=w[3:]
r=r.split(); 
try: p,f=int(r[2])-int(r[0]),int(r[3])-int(r[1])
except Exception: p=f=-1
print('%-14s warm %5.1f  lost %4d of %6d | %s | %s'%(c,sum(warm)/max(1,len(warm)) if len(v)==len(w) else 0,f,p,' '.join(v),' '.join(r[4:])))
P
done
