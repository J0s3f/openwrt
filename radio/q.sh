# runs on the router: load of the chip, air time and link for 7 s
q() { echo "r $1 $2" > /proc/inicmeas; cat /proc/inicmeas; }
s() { echo "$(q 1f000010 8) $(q 1f000030 7)"; }
echo tap1 > /proc/inicmeas; q 10181720 8 >/dev/null; q 10181130 3 >/dev/null; q 10181700 6 >/dev/null; a=$(s); c=$(head -1 /proc/stat); sleep 7; b=$(s); d=$(head -1 /proc/stat); ag=$(q 10181720 8); ch=$(q 10181130 3); tx=$(q 10181700 6)
echo "$a $b" | awk '{for(i=1;i<=15;i++)d[i]=($(i+15)-$i+4294967296)%4294967296; t=d[10]+d[11]; e=d[12]+d[13]; printf "Chip: busy %.1f%%; radio queue busy %.1f%% of time, mean depth %.1f; TX %d RX %d TXDROP %d RXDROP %d reports %d MAXLOOP %d us STAFULL %d\n",100*d[10]/t,100*d[12]/e,d[14]/d[15],d[1],d[2],d[3],d[4],d[7],$23/200,d[9]}'
echo "$ag" | awk '{printf "A-MPDU-lengths:"; for(i=1;i<=8;i++){printf " %d:%d %d:%d",2*i-1,$i%65536,2*i,int($i/65536)}; print ""}'
echo "$ch" | awk '{printf "channel free %d busy %d (%.0f%%)\n",$1,$2,100*$2/($1+$2+1)}'
echo "$tx" | awk '{printf "RX CRC errors %d, TX failed %d, TX ok %d, retries %d, underrun %d, length0 %d\n",$1%65536,$4%65536,$5%65536,int($5/65536),int($6/65536),$6%65536}'
echo "$c $d" | awk '{for(i=2;i<=9;i++){x[i]=$(i+11)-$i;s+=x[i]} printf "Host-CPU free %d%% system %d%% softirq %d%%\n",100*x[5]/s,100*x[4]/s,100*x[8]/s}'
echo tap0 > /proc/inicmeas; cat /proc/inicmeas | grep -A9 'sleep-Bit'
