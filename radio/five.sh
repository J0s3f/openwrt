# five.sh : signal of several networks at the laptop while the router sends
sc() { powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "& ./wifiscan.ps1 N65U | Out-Null; netsh wlan show networks mode=bssid" | tr -d '\r' | awk -v w="$1" '/^SSID/{s=$4} /Signal/&&s~/N65U/{o=o" "s"="$3} END{print w": "o}'; }
coproc E { timeout 200 ssh -o BatchMode=yes pi@esp-host 'timeout 200 python3 /tmp/esprun.py /dev/ttyACM0' 2>/dev/null; }
c() { echo "$1" >&${E[1]}; while read -r -t 45 l <&${E[0]}; do [ "$l" = "#" ] && break; echo "   S3 $l" | cut -c1-60; done; }
c "C N65U-OWE-Test"; sc rest; sc rest
for k in 1 2; do echo "T 24" >&${E[1]}; sleep 3; sc Last; sc Last; sc Last; while read -r -t 45 l <&${E[0]}; do [ "$l" = "#" ] && break; echo "   S3 $l" | cut -c1-60; done; sleep 3; sc rest; sc rest; done
exec {E[1]}>&-
