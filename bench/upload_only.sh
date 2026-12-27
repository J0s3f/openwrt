#!/bin/bash
# upload_only.sh : upload only, order own vendor vendor own own vendor, 5x 10 s each
Z=own; for f in own vendor vendor own own vendor vendor own; do [ $f != $Z ] && { bash bench/switch_to.sh $f >/dev/null 2>&1; Z=$f; }
for i in 1 2 3 4; do u=$(timeout 30 python speed.py 192.168.77.109 10 up | tr -dc '0-9.'); echo "$(date +%T) VALUE $f up $u down 0"; sleep 3; done; done; echo END
