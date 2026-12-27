# aggregate sizes for each setting during a download (runs on the router)
M=/proc/inicmeas; g() { for a in 10181720 10181724 10181728 1018172c 10181730 10181734 10181738 1018173c; do echo "r $a 1" > $M; cat $M; done | awk '/^[0-9]+/{v=$1; l=v%65536; h=int(v/65536); printf "%d %d ",l,h}'; echo; }
s() { echo "r 1f000038 1" > $M; cat $M | tr -dc '0-9 '; }; t() { echo "r 1f000010 1" > $M; cat $M | tr -dc '0-9 '; }
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); b() { cat /sys/class/net/$D/statistics/tx_bytes; }
for r in 1 2 3; do for n in 16 24 32 64; do echo $n > /sys/module/rt2800eth/parameters/agg; sleep 1; g >/dev/null; m0=$(s); t0=$(t); b0=$(b); sleep 3; b1=$(b); echo "agg $n: $(((b1-b0)*8/3000000)) Mbit/s TX $(($(t)-t0)) added $(($(s)-m0)) | $(g)"; done; done; echo 16 > /sys/module/rt2800eth/parameters/agg
