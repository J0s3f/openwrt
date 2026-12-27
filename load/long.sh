# long.sh NAME IDX SEC SIZE KBIT POWER_mBm PROG : load with a fixed rate, seen by router and laptop at the same time
cd "$(dirname "$0")/.."; . bench/fw.sh; O=load/lang-$1; con >/dev/null || echo "laptop not connected"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File load/lapt.ps1 -sec $(($3 + 16)) > $O.laptop.txt & 
timeout 20 ssh -T $SSHO root@192.168.1.1 'cat > /tmp/fw/long_r.sh' < load/long_r.sh
echo "sh /tmp/fw/long_r.sh $2 $3 $4 $5 $6 /tmp/fw/$7" | timeout $(($3 + 60)) bash router.sh > $O.router.txt; wait
echo "== $1: idx $2, $5 kbit/s each, $6 mBm, $7"; tr -d '\r' < $O.router.txt | cut -c1-170; awk '{printf "%s %s %s | ",$2,$3,$5}' $O.laptop.txt | tr -d '\r'; echo
