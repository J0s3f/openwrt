# busy.sh : how busy the channel is without own load
cat <<'X' | timeout 15 bash router.sh
W=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); f() { iw dev $W survey dump | awk '/in use/{u=1} u&&/active/{a=$4} u&&/busy/{b=$4;print a,b;exit}'; }; a=$(f); sleep 5; b=$(f); echo $a $b | awk '{printf "channel busy without own load: %d %%\n",($4-$2)*100/($3-$1)}'
X
