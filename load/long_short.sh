# long_short.sh NAME IDX SEC SIZE KBIT POWER PROG : long.sh as one line per 3 s, router and laptop
cd "$(dirname "$0")/.."; bash load/long.sh "$@" > load/o.txt; head -1 load/o.txt
awk 'function va(n,  i){for(i=1;i<NF;i++)if($i==n)return $(i+1);return "-"} function sg(){return $NF=="station"?"none":$NF} $2=="beacons"{if($1%3==2){printf "%s:%d/s sig %s fail %s ina %s | ",$1,($7-l)/3,sg(),va("txfailed"),va("inactive")} if($1%3==2||!l)l=$7}' load/o.txt; echo; tail -1 load/o.txt | tr '|' '\n' | awk 'NR%2{sub(/rssi=/,"",$3);sub(/on=/,"",$2);printf "%s:%s%s ",$1,$3,$2=="True"?"":"(off)"}'; echo
