#!/bin/bash
# tcp.sh NAME COUNT : 10 s upload; TCP retransmissions on the client, order/duplicates on the router
w() { powershell.exe -NoProfile -Command '$s=[Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetTcpIPv4Statistics(); "$($s.SegmentsSent) $($s.SegmentsResent)"' | tr -d '\r'; }
r() { cat <<'X' | timeout 10 bash router.sh
awk '/^Tcp:/{if(!h){h=1}else{printf "rx=%s tx=%s ",$11,$12}} END{}' /proc/net/snmp; awk '/^TcpExt/{if(!h){split($0,n);h=1}else{for(i=2;i<=NF;i++)if(n[i]~/OFOQueue|DSACKOldSent|DSACKOfoSent|TCPOFOMerge|RcvPruned|TCPBacklogDrop|DelayedACKs$/)printf "%s=%s ",n[i],$i}}' /proc/net/netstat; echo
X
}
for i in $(seq $2); do a=$(w); b=$(r); u=$(python speed.py 192.168.77.109 10 up | tr -dc '0-9.'); c=$(w); d=$(r)
 python - "$1" "$u" "$a" "$c" "$b" "$d" <<'P'
import sys
n,u,a,c,b,d=sys.argv[1:]; a=a.split(); c=c.split(); f=lambda s:{k:int(v) for k,v in (x.split('=') for x in s.split())}; b,d=f(b),f(d)
print(n,'up',u,'| client sent %d repeated %d |'%(int(c[0])-int(a[0]),int(c[1])-int(a[1])),'Router',' '.join('%s %d'%(k,d[k]-b[k]) for k in d))
P
sleep 3; done
