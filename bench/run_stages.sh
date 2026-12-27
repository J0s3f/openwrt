# run_stages.sh "STAGES" "CHANNELS" [BW] ["rd ru nd nu"] [ROUNDS] : throughput and idle CPU per direction. STAGE - = keep what is loaded
cd "$(dirname "$0")/.."; . bench/fw.sh
cat > bench/run_r.sh <<'X'
M=/proc/inicmeas; r() { echo "r $1 $2" > $M; cat $M | tr '\n' ' '; }
z() { echo "$(head -1 /proc/stat | cut -d' ' -f3-) $(r 1f000010 8) $(r 1f000030 2) $(awk '/eth0:/{sub(/.*:/,""); print $2,$10}' /proc/net/dev)"; }
a=$(z); for i in 1 2 3 4 5 6 7 8 9; do sleep 1; b=$(z); echo "$a $b" | awk '{n=NF/2; for(i=1;i<=n;i++) d[i]=$(i+n)-$i; s=0; for(i=1;i<=10;i++) s+=d[i]; print 100*d[4]/s,d[11],d[12],d[13]+d[14]+d[15],d[17],d[20],d[21],d[22]}'; a=$b; done
X
for ka in $2; do for v in $1; do [ $v = - ] || timeout 100 bash bench/load_stage.sh $v $ka ${3:-20} > /dev/null; con || { echo "$v k$ka no connection"; continue; }
for n in $(seq ${5:-1}); do for t in ${4:-rd ru nd nu}; do case $t in rd) c="speed.py 192.168.77.109 8 down";; ru) c="speed.py 192.168.77.109 8 up";; nd) c="bench/forward.py 8 down";; nu) c="bench/forward.py 8 up";; esac
(timeout 25 bash router.sh < bench/run_r.sh > bench/b.out 2>&1) & sleep 2.5; o=$(timeout 25 python $c 2>&1 | grep -oE '[0-9.]+ Mbit' | tr -dc '0-9.'); wait
echo "$(date +%T) $v k$ka/${3:-20} $t ${o:--} | $(sort -n bench/b.out | head -5 | awk '{for(i=1;i<=8;i++)s[i]+=$i; n++} END{if(n) printf "idle %d%% chipTX %d RX %d dropped %d ST %d RXshort %d | eth in %d out %d", s[1]/n,s[2]/n,s[3]/n,s[4]/n,s[5]/n,s[6]/n,s[7]/n,s[8]/n}')"; done; done; done; done
