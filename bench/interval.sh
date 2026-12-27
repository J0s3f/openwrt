# interval.sh SEC... : throughput with different intervals of the VCO calibration
. bench/sets.sh
for I in "$@"; do
 A=$(powershell.exe -NoProfile -ExecutionPolicy Bypass -File bench/connect_open.ps1 | tail -1)
 Z=$I; T=1; [ $I = 10 ] && { Z=1; T=0; }
 { cat <<X
W=\$(iw dev | awk '/Interface/{i=\$2} /OPEN/{print i}'); st() { iw dev \$W station dump | awk '/tx packets/{p=\$3} /tx retries/{r=\$3} /tx failed/{f=\$3} END{print p+0,r+0,f+0}'; }
st; n=0; while [ \$n -lt 44 ]; do [ $T = 1 ] && [ \$((n % $Z)) = 0 ] && echo vco > /proc/inicmeas; sleep 1; n=\$((n+1)); done; st
X
 } > bench/iv.sh
 timeout 60 bash router.sh < bench/iv.sh > bench/iv.out 2>&1 & sleep 1
 K=$(timeout 60 python bench/curve.py $IP 42 2>&1 | tail -1); wait
 echo "$(date +%T) all $I s | $K | $(tr '\n' ' ' < bench/iv.out | awk '{printf "%d frames %d%% retries %d lost",$4-$1,($5-$2)*100/($4-$1+1),$6-$3}')" | tee -a bench/interval.txt
done
