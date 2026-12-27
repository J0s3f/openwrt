#!/bin/bash
# series.sh BW "CHANNELS" "ORDER(vendor|own ...)" START : all channels per firmware, 5 s up and 5 s down on each
cd "$(dirname "$0")/.."; . bench/fw.sh; Z=$4
for f in $3; do [ $f != "$Z" ] && { $f $1 >/dev/null 2>&1; Z=$f; }; for c in $2; do chan $f $c $1; measure $f $c $1; done; done; echo END
