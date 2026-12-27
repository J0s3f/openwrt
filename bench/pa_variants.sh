# pa_variants.sh CHANNEL SEC "name|adr=value,adr=value" ... : level at the ESP32 and throughput for each set of registers
cd "$(dirname "$0")/.."; K=$1; S=$2; shift 2
(timeout 100 ssh -o ConnectTimeout=6 -o BatchMode=yes pi@esp-host "cd /tmp/n65u; python3 espcmd.py /dev/ttyACM0 80 'S $K 59 02:00:00:00:00:B1 02:00:00:00:00:11'" > bench/listen.txt 2>/dev/null) & T0=$(date +%s%N); sleep 3.5; : > bench/pavar.log
for v in "$@"; do n=${v%%|*}; r=${v#*|}; w=""; [ "$r" != "$v" ] && for x in ${r//,/ }; do w="$w echo w ${x%=*} ${x#*=} > /proc/inicmeas;"; done
echo "for i in \$(seq $((S*3+3))); do $w sleep 0.3 2>/dev/null || sleep 1; done; true" | timeout $((S+8)) bash router.sh > /dev/null 2>&1 & W=$!
sleep 1; a=$(( ($(date +%s%N)-T0)/1000000000 )); o=$(python speed.py 192.168.77.109 $S down 2>/dev/null | tr -dc '0-9.'); b=$(( ($(date +%s%N)-T0)/1000000000 )); echo "$n;$a;$b;$o" >> bench/pavar.log; wait $W; done; wait
python - <<'P'
sig={}
for l in open('bench/listen.txt',errors='replace'):
    if l.startswith('SIG'): p=l.split(); sig[int(p[1])]=[int(x) for x in p[2:]]
print('rest', [sig[i][0] for i in range(0,3)])
for l in open('bench/pavar.log'):
    n,a,b,o=l.strip().split(';'); print('%-22s %6s Mbit/s Beacon per second %s'%(n,o or '-',' '.join(str(sig.get(i,[0])[0]) for i in range(int(a)-1,int(b)+1))))
P
