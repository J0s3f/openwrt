#!/bin/bash
# run.sh SRC_DIR OUT_DIR NAME [main.c]: builds the simulation, NAME is new or old
set -e
here=$(dirname "$(readlink -f "$0")")
src=$1 out=$2 name=$3 main=${4:-$1/main.c}
mkdir -p "$out"
python3 "$here/prep.py" "$main" "$out/$name.inc"
g++ -std=c++17 -O2 -g -fpermissive -w -no-pie -static-libstdc++ -I"$src" -I"$here" \
	-DFW="\"$out/$name.inc\"" -o "$out/sim-$name" "$here/sim.cc" $SIMFLAGS
echo "$out/sim-$name"
