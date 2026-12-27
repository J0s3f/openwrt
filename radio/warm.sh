# warm.sh : download of the client before and after load to another station
IP=192.168.77.109; eval "$(sed -n "/^lib='/,/^run()/p" radio/ab.sh)"
coproc E { timeout 500 ssh -o BatchMode=yes pi@esp-host 'timeout 500 python3 /tmp/esprun.py /dev/ttyACM0' 2>/dev/null; }
c() { echo "$1" >&${E[1]}; while read -r -t 45 l <&${E[0]}; do [ "$l" = "#" ] && break; echo "   S3 $l" | cut -c1-110; done; }
m() { R=$(timeout 20 python speed.py $IP 5 down 2>&1 | tail -1 | grep -oE '[0-9.]+ Mbit'); echo "$(date +%T) $1: ${R:-stopped} $(run sta)"; }
c "C N65U-OWE-Test"
for i in 1 2 3; do sleep 45; m "client, Router rested"; sleep 45; c "T 25"; m "client, Router by S3 under load"; done
exec {E[1]}>&-
SEC=7 bash radio/ab.sh $IP 4 "M134c=47d00407" "M134c=47d01f0f" "M134c"; bash radio/ab.sh $IP 1 "M134c=47d00407" "M134c=47d00407" M134c | tail -1; echo END
