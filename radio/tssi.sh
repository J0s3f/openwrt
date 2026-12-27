# tssi.sh : transmit level at the router and at the ESP32 with normal and reduced power
IP=192.168.77.109; L="$(cat radio/lib.sh)"; LM=$(echo "ip neigh show $IP" | timeout 8 bash router.sh | grep -oE '([0-9a-f]{2}:){5}[0-9a-f]{2}' | head -1)
for v in normal minus6; do
 [ $v = normal ] && W="M1314=77777777 M1318=66776677 M131c=66773355 M1320=66771155 M1324=3355" || W="M1314=11111111 M1318=110011 M131c=110000 M1320=110000 M1324=0"
 echo "$L
do1 $W" | timeout 9 bash router.sh
 for p in ttyACM0 ttyUSB0; do timeout 330 ssh -o BatchMode=yes pi@esp-host "timeout 325 python3 /tmp/listen.py /dev/$p 4 $LM" 2>/dev/null > radio/level-$v-$p.txt & done; sleep 3
 (echo "$L"; echo 'for i in $(seq 236); do printf "%s " $(date +%s); chk B49 B49 B49 B1 M1314 M1318 M131c M1320 M1324 M1328; echo "tx $(sta)"; sleep 1; done') | timeout 262 bash router.sh > radio/tssi-$v.txt &
 sleep 30; echo "$v load ab $(date +%s)"; timeout 150 python speed.py $IP 120 down 2>&1 | tail -1; echo "$v load to $(date +%s)"; wait
done
echo "$L
do1 M1314=77777777 M1318=66776677 M131c=66773355 M1320=66771155 M1324=3355; chk M1314 M1318 M131c M1320 M1324" | timeout 9 bash router.sh; echo; echo END
