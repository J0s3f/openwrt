#!/bin/bash
# ab.sh IP PAIRS "A writes" "B writes" "check" : writes = list like R31=80 B66=38 M1334=0 VCO
IP=$1; N=$2; A=$3; B=$4; C=$5
lib='M=/proc/inicmeas
g() { echo "r $1 1" > $M; read x < $M; echo $((x)); }
s() { echo "w $1 $2" > $M; read x < $M; }
rr() { s 10180500 $(printf %x $((0x20000|$1<<8))); printf "R$1=%02x " $(($(g 10180500)&255)); }
rw() { s 10180500 $(printf %x $((0x30000|$1<<8|0x$2))); g 10180500 >/dev/null; }
br() { s 1018101c $(printf %x $((0xb0000|$1<<8))); printf "B$1=%02x " $(($(g 1018101c)&255)); }
bw() { s 1018101c $(printf %x $((0xa0000|$1<<8|0x$2))); }
do1() { for o in $*; do k=${o%%=*}; v=${o#*=}; case $k in R*) rw ${k#R} $v;; B*) bw ${k#B} $v;; M*) s 1018${k#M} $v;;
 VCO|SHAM) t=$(g 10181328); s 10181328 $(printf %x $((t&~0xf0f))); [ $k = VCO ] && rw 3 98 || rw 3 18; g 10181328 >/dev/null; g 10181328 >/dev/null; s 10181328 50f0a;; esac; done; }
chk() { for k in $*; do case $k in R*) rr ${k#R};; B*) br ${k#B};; M*) printf "$k=%x " $(g 1018${k#M});; esac; done; }
sta() { m=$(ip neigh show '$IP' | grep -oE "([0-9a-f]{2}:){5}[0-9a-f]{2}" | head -1); d=$(ip neigh show '$IP' | sed "s/.*dev \([^ ]*\).*/\1/" | head -1); iw dev $d station get $m | awk "/signal:/{s=\$2} /tx packets/{p=\$3} /tx retries/{r=\$3} /tx failed/{f=\$3} END{print p+0,r+0,f+0,s}"; }
'
run() { (echo "$lib"; echo "$1") | timeout 9 bash "$(dirname "$0")/../asus.sh" | tr '\n' ' '; }
for i in $(seq $N); do for w in old new; do [ $w = old ] && S=$A || S=$B
 read a b c d <<<"$(run "do1 $S; sta")"; R=$(timeout 25 python speed.py $IP ${SEC:-8} down 2>&1 | tail -1 | grep -oE '[0-9.]+ Mbit'); read e f g h k <<<"$(run "sta; chk $C")"
 echo "$i $w [$S] ${R:-stopped} Frames $((e-a)) retries $((f-b)) failed $((g-c)) Signal $h | $k"; done; done
