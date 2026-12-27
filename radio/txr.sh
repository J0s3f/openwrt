# txr.sh IP VALUE... : download of the client, TX_PWR_CFG_0..2 set to VALUE (hex) or vendor
IP=$1; shift; O="77777777 66776677 66773355"
r() { timeout 8 bash router.sh | tr '\n' ' '; }
for p in "$@"; do i=0; W=""
 for a in 1314 1318 131c; do i=$((i+1)); v=$(echo $O | cut -d' ' -f$i); [ $p = vendor ] || v=$p; W="$W echo 'w 1018$a $v' > \$M; read x < \$M;"; done
 S='D=$(iw dev | grep -B9 "ssid N65U-OWE-Test" | awk "/Interface/{i=\$2} END{print i}"); iw dev $D station dump | awk "/signal:/{s=\$2} /tx packets/{p=\$3} /tx retries/{r=\$3} /tx failed/{f=\$3} END{print p,r,f,s}"; for a in 1314 1318 131c; do echo "r 1018$a 1" > $M; read x < $M; printf "%x " $x; done'
 A=$(echo "M=/proc/inicmeas; $W $S" | r); R=$(timeout 25 python speed.py $IP 7 down 2>&1 | tail -1); B=$(echo "M=/proc/inicmeas; $S" | r); N=$(powershell.exe -NoProfile -Command "(netsh wlan show interfaces) -match 'Signal|Rssi'" | tr -d '\r' | tr -s ' ' | tr '\n' ' ')
 read a b c d <<<"$A"; read e f g h <<<"$B"; echo "$p: $R | Frames $((e-a)) Wdh $((f-b)) failed $((g-c)) | after $h | $N"
done
