# calrun.sh NAME VCO GAIN TUNE IDX SEC SIZE KBIT : load with the calibrations switched on or off
cd "$(dirname "$0")/.."; . bench/fw.sh; con >/dev/null || con >/dev/null; sleep 3
echo "cd /sys/module/rt2800eth/parameters; echo $2 > t_vco; echo $3 > t_gain; echo $4 > t_tune; dmesg -c > /dev/null" | timeout 20 bash router.sh
bash load/long_short.sh $1 $5 $6 $7 $8 2000 udpq2
S=$(awk '/^T /{print $2}' load/lang-$1.router.txt); echo "dmesg" | timeout 20 bash router.sh | tr -d '\r' | awk -v s=$S -F'[][]' '/CAL/{split($3,a," ");printf "%.1f:%s%s ",$2-s,a[4],a[5]=="0"?"(off)":""} /CAL vco/{if($0!~/st 0/)printf "(%s) ",$3}'; echo
