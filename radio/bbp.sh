# runs on the router: all BBP and RF registers
M=/proc/inicmeas
b() { printf 'w 1018101c %x\n' $((0xb0000 | $1 << 8)) > $M; read x < $M; echo 'r 1018101c 1' > $M; read v < $M; printf 'B%d %02x\n' $1 $((v & 255)); }
r() { printf 'w 10180500 %x\n' $((0x20000 | $1 << 8)) > $M; read x < $M; echo 'r 10180500 1' > $M; read v < $M; printf 'R%d %02x\n' $1 $((v & 255)); }
i=0; while [ $i -lt 180 ]; do b $i; i=$((i+1)); done; i=0; while [ $i -lt 64 ]; do r $i; i=$((i+1)); done
