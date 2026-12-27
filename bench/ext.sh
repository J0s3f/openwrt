# runs on the router: how busy the primary and the extension channel are, K is a label
I=$(iw dev | awk '/OPEN|OWE/{print i}/Interface/{i=$2}' | head -1)
s() { iw dev $I survey dump | awk '/active time/{a+=$(NF-1)} /channel busy time/&&!/ext/{b+=$(NF-1)} /extension/{e+=$(NF-1)} END{print a+0,b+0,e+0}'; }
A=$(s); sleep 5; B=$(s); echo $A $B | awk -v k="$K" '{printf "%s: primary busy %.0f%%, extension %.0f%%\n", k, ($5-$2)*100/($4-$1+0.01), ($6-$3)*100/($4-$1+0.01)}'
