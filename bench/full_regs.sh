# full_regs.sh FILE : all RF/BBP/MAC values
{ sed -n "/^lib='/,/^'/p" radio/ab.sh | sed "s/^lib='//; s/^'\$//"; cat <<'X'
i=0; while [ $i -lt 64 ]; do rr $i; i=$((i+1)); done; echo; i=0; while [ $i -lt 200 ]; do br $i; i=$((i+1)); done; echo
i=$((0x1000)); while [ $i -lt $((0x1420)) ]; do printf "M%x " $i; echo "r $(printf %x $((0x10180000+i))) 8" > $M; read x < $M; echo $x; i=$((i+32)); done
X
} | timeout 50 bash router.sh > $1; wc $1
