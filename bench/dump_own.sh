# runs on the router: all registers with our firmware (kernel/inicmeas)
echo "#mac"
# all MAC registers except the counters that are cleared when read
i=0; while [ $i -lt 1792 ]; do a=$(printf %x $((0x10181000+i))); [ $i -lt 304 -o $i -gt 316 ] && { echo "r $a 8" > /proc/inicmeas; echo "$a $(cat /proc/inicmeas)"; }; i=$((i+32)); done
echo "r 10180400 8" > /proc/inicmeas; echo "10180400 $(cat /proc/inicmeas)"; echo "r 10180420 8" > /proc/inicmeas; echo "10180420 $(cat /proc/inicmeas)"
for i in 200 220 580 5a0; do echo "r 10180$i 8" > /proc/inicmeas; echo "10180$i $(cat /proc/inicmeas)"; done
echo "#bbprf"
M=/proc/inicmeas
b() { printf 'w 1018101c %x\n' $((0xb0000 | $1 << 8)) > $M; read x < $M; echo 'r 1018101c 1' > $M; read v < $M; printf 'B%d %02x\n' $1 $((v & 255)); }
r() { printf 'w 10180500 %x\n' $((0x20000 | $1 << 8)) > $M; read x < $M; echo 'r 10180500 1' > $M; read v < $M; printf 'R%d %02x\n' $1 $((v & 255)); }
i=0; while [ $i -lt 256 ]; do b $i; i=$((i+1)); done; i=0; while [ $i -lt 64 ]; do r $i; i=$((i+1)); done
