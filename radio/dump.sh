# all MAC registers except the counters that are cleared when read
i=0; while [ $i -lt 1792 ]; do a=$(printf %x $((0x10181000+i))); [ $i -lt 304 -o $i -gt 316 ] && { echo "r $a 8" > /proc/inicmeas; echo "$a $(cat /proc/inicmeas)"; }; i=$((i+32)); done
echo "r 10180400 8" > /proc/inicmeas; echo "10180400 $(cat /proc/inicmeas)"; echo "r 10180420 8" > /proc/inicmeas; echo "10180420 $(cat /proc/inicmeas)"
