# runs on the router: one line per second for watch.sh
M=/proc/inicmeas; r() { echo "r $1 $2" > $M; cat $M | tr '\n' ' '; }
D=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}'); S=02:00:00:00:00:11
b() { iw dev $D survey dump | awk '/in use/{f=1} f&&/\tchannel active/{a=$4} f&&/\tchannel busy/{b=$4} f&&/extension/{e=$5; if(a>0) print a,b,e; f=0}' | sort -n | tail -1; }
z() { echo "$(r 1f000010 2)$(r 1f000024 1)$(b) $(iw dev $D station get $S 2>/dev/null | awk '/signal:/{s=$2} /tx retries/{t=$3} /tx failed/{f=$3} /tx packets/{p=$3} /tx bitrate/{x=$3"/"$5"/"($0~/40MHz/?40:20)} /rx bitrate/{y=$3"/"$5"/"($0~/40MHz/?40:20)} END{print p+0,t+0,f+0,s+0,x,y}')"; }
a=$(z); while [ -e /tmp/wach ]; do sleep 1; c="$(r 10181700 3)"; b=$(z); echo "$(date +%T) $a $b $c" | awk '{printf "%s cTX %d cRX %d | air %d%% bus %d%% ext %d%% | sta tx %d retries %d lost %d sig %s tx %s rx %s | CRC/PHY %x PLCP/fCCA %x dup/ovf %x\n",$1,$14-$2,$15-$3,100,($17>$5||1)?($18-$6)*100/(($17-$5)+.1):0,($19-$7)*100/(($17-$5)+.1),$20-$8,$21-$9,$22-$10,$23,$24,$25,$26,$27,$28}'; a=$b; done
