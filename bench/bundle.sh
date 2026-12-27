# bundle.sh CHANNEL : 8 s download, the aggregate counters of the chip every second
cd "$(dirname "$0")/.."; . bench/fw.sh; [ -n "$1" ] && chan own $1 20; con
cat > bench/b.sh <<'X'
M=/proc/inicmeas; r() { echo "r $1 $2" > $M; cat $M; }
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); S=02:00:00:00:00:11
st() { iw dev $D station get $S | awk '/tx packets/{p=$3} /tx retries/{r=$3} /tx failed/{f=$3} /tx bitrate/{b=$5$6} END{print p,r,f,b}'; }
r 10181720 8 >/dev/null; r 1018170c 3 >/dev/null; a=$(st); echo "before $a"
for i in 1 2 3 4 5 6 7; do sleep 1; echo "A $(r 10181720 8) T $(r 1018170c 3) S $(st)"; done
echo "survey"; iw dev $D survey dump | grep -A5 'in use' | grep -E 'active|busy|transmit' | tail -3
X
(timeout 25 bash router.sh < bench/b.sh > bench/b.out 2>&1) & sleep 1; python speed.py 192.168.77.109 9 down; wait
python - <<'P'
import re
for l in open('bench/b.out'):
    m=re.match(r'A (.*) T (.*) S (.*)',l)
    if not m: print(l.strip()); continue
    v=[int(x) for x in m[1].split()]; c=[]
    for x in v: c+= [x&0xffff,x>>16]
    n=sum(c); f=sum((i+1)*x for i,x in enumerate(c)); print('sent %5d packets %6d mean %.1f | %s | T %s | %s'%(n,f,f/max(n,1),' '.join(map(str,c)),' '.join('%x'%int(x) for x in m[2].split()),m[3]))
P
