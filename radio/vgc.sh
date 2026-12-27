#!/bin/bash
# vgc.sh REG VALUE... : download/upload of the ESP32 with different BBP values
R=$1; shift
coproc E { timeout 200 ssh -o BatchMode=yes pi@esp-host 'timeout 200 python3 /tmp/esprun.py /dev/ttyUSB0' 2>/dev/null; }
c() { echo "$1" >&${E[1]}; while read -r -t 40 l <&${E[0]}; do [ "$l" = "#" ] && break; echo "   $l" | sed -E 's/Pausen ms/P/; s/auth 9 //'; done; }
c "C N65U-OWE-Test"
for v in "$@"; do
 echo "echo 'w 1018101c $(printf %x $((0xa0000 | R<<8 | v)))' > /proc/inicmeas; read x < /proc/inicmeas; echo 'r 10181700 1' > /proc/inicmeas; read x < /proc/inicmeas" | timeout 6 bash router.sh
 echo "BBP $R = $v"
 c "T 5"; c "P 5"
 echo "   Asus: $(echo "echo 'r 10181700 1' > /proc/inicmeas; read v < /proc/inicmeas; echo CRC errors \$((v & 65535)); echo 'w 1018101c $(printf %x $((0xb0000 | R<<8)))' > /proc/inicmeas; read x < /proc/inicmeas; echo 'r 1018101c 1' > /proc/inicmeas; read v < /proc/inicmeas; printf 'R=%02x' \$((v&255))" | timeout 6 bash router.sh | tr '\n' ' ')"
done
exec {E[1]}>&-
