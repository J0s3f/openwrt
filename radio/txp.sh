# txp.sh IP DBM... : download of the client at different power levels (not saved)
IP=$1; shift
st() { echo 'D=$(iw dev | grep -B9 "ssid N65U-OWE-Test" | awk "/Interface/{i=\$2} END{print i}"); '"$1"' iw dev $D info | awk "/txpower/{print \$2}"; iw dev $D station dump | awk "/tx packets/{p=\$3} /tx retries/{r=\$3} /tx failed/{f=\$3} END{print p,r,f}"; for a in 13b0 1314 1318 131c; do echo "r 1018$a 1" > /proc/inicmeas; read x < /proc/inicmeas; printf "%x " $x; done' | timeout 8 bash router.sh | tr '\n' ' '; }
for p in "$@"; do
 A=$(st "iw dev \$D set txpower fixed $((p*100));"); R=$(timeout 25 python speed.py $IP 8 down 2>&1 | tail -1); B=$(st "")
 echo "$p dBm: $R | $A| $B"
done
