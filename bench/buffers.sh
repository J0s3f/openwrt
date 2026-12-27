# runs on the router: how full the radio memory is, once a second
M=/proc/inicmeas; r() { echo "r $1 $2" > $M; cat $M | tr '\n' ' '; }
for i in $(seq 10); do a="$(r 1f000034 6)"; c="$(r 1f000010 7)"; sleep 1; b="$(r 1f000034 6)"; d="$(r 1f000010 7)"; echo "$a $b $c $d" | awk '{for(i=1;i<=6;i++){x[i]=$(i+6)-$i;if(x[i]<0)x[i]+=4294967296;s+=x[i]} printf "radio buffer idle %2d%% | to 1 packet %2d%% | 2 %2d%% | 3-4 %2d%% | 5-8 %2d%% | more %2d%% | TX %d RX %d\n",100*x[1]/s,100*x[2]/s,100*x[3]/s,100*x[4]/s,100*x[5]/s,100*x[6]/s,$20-$13,$21-$14}'; done
