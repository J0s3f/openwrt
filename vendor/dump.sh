# runs on the router: registers of the vendor firmware through its private requests
cd /tmp/fw; R="./inicreg eth0.1 02:00:00:00:00:b0"
a=""; i=0; while [ $i -lt 64 ]; do a="$a 500=$(printf %08x $((0x20000|i<<8))) 500"; i=$((i+1)); done
echo "#rf"; $R 8be5 $a | grep -v '^$'
a=""; i=$((0x1000)); while [ $i -lt $((0x1700)) ]; do a="$a $(printf %04x $i)"; i=$((i+4)); done
echo "#mac"; $R 8be5 $a | grep -v '^$'
echo "#bbp"; $R 8be3 "" | grep -v '^$'
