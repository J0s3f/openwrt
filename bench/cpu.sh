# CPU shares and chip counters every second
M=/proc/inicmeas; r() { echo "r $1 $2" > $M; cat $M | tr '\n' ' '; }
ip link show eth0 | head -1; dmesg | grep -iE "frames of|warn|mtu" | tail -3
for i in 1 2 3 4 5 6; do a=$(head -1 /proc/stat); x=$(r 1f000010 9); e=$(cat /sys/class/net/eth0/statistics/tx_packets /sys/class/net/eth0/statistics/rx_packets | tr '\n' ' '); q=$(awk '/ethernet|eth0/{print $2}' /proc/interrupts | head -1); sleep 1
b=$(head -1 /proc/stat); y=$(r 1f000010 9); f=$(cat /sys/class/net/eth0/statistics/tx_packets /sys/class/net/eth0/statistics/rx_packets | tr '\n' ' '); w=$(awk '/ethernet|eth0/{print $2}' /proc/interrupts | head -1)
echo "$a $b" | awk '{n=NF/2;s=0;for(i=2;i<=n;i++){d[i]=$(i+n)-$i;s+=d[i]} printf "sys %d idle %d sirq %d | ",100*d[4]/s,100*d[5]/s,100*d[8]/s}'
echo "$x $y" | awk '{n=NF/2; printf "chip TX %d RX %d TXDROP %d RXDROP %d RXBAD %d PART %d STATUS %d STAFULL %d | ",$(1+n)-$1,$(2+n)-$2,$(3+n)-$3,$(4+n)-$4,$(5+n)-$5,$(6+n)-$6,$(7+n)-$7,$(9+n)-$9}'
echo "$e $f" | awk '{printf "eth tx %d rx %d | ",$3-$1,$4-$2}'; echo "irq $((w-q))"; done
