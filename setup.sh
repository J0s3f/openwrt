#!/bin/bash
# setup.sh CLIENT_MAC AP_MAC_PREFIX : puts your addresses in place of the placeholders
# The firmware is told apart by the last digit of the BSSID: ...b0 vendor, ...b1 own. Example: setup.sh 12:34:56:78:9a:bc 12:34:56:00:00:b
cd "$(dirname "$0")"; [ $# = 2 ] || { sed -n 2,3p "$0"; exit 1; }
C=$(echo "$1" | tr A-F a-f) A=$(echo "$2" | tr A-F a-f)
grep -rlE '02:00:00:00:00:(11|[bB])' --include=*.sh --include=*.py --include=*.ps1 bench load radio vendor | xargs sed -i "s/02:00:00:00:00:11/$C/g; s/02:00:00:00:00:b/$A/g; s/02:00:00:00:00:B/$(echo "$A" | tr a-f A-F)/g"
