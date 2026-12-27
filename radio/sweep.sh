#!/bin/bash
# sweep.sh IP REG VALUE... : download with different register values
IP=$1; R=$2; shift 2
for w in "$@"; do echo "=== down, $R=$w: $(timeout 25 python speed.py $IP 9 down 2>&1 | tail -1 >radio/sp & sleep 1; (echo "echo 'w $R $w' > /proc/inicmeas; cat /proc/inicmeas >/dev/null"; cat radio/q.sh) | timeout 16 bash router.sh | grep -vE '^RX CRC|^sleep|Host|^ok|^silent|^   ok|Kanal' | sed -E 's/Chip: .*busy/air queue busy/; s/ TXDROP.*//' > radio/sq; wait; cat radio/sp)"; cat radio/sq; done
