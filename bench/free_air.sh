# free_air.sh "CHANNELS" : how busy each channel is without own load (20 MHz)
cd "$(dirname "$0")/.."; . bench/fw.sh; netsh wlan disconnect interface=WiFi >/dev/null
for c in $1; do chan own $c 20; echo "D=\$(iw dev | awk '/Interface/{i=\$2} /OPEN/{print i}'); z() { iw dev \$D survey dump | awk -v q=$((2407+5*c)) '/frequency/{f=(\$2==q)} f&&/\tchannel active/{a=\$4} f&&/\tchannel busy/{print a,\$4}'; }; a=\$(z); sleep 7; b=\$(z); echo \$a \$b | awk '{printf \"k$c %d%% \",(\$4-\$2)*100/(\$3-\$1+.1)}'" | timeout 14 bash router.sh; done; echo
