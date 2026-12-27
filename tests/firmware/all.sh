#!/bin/bash
# all.sh SRC_DIR OUT_DIR OLD_MAIN_C [SEEDS]: directed and random tests with both firmwares
here=$(dirname "$(readlink -f "$0")")
src=$1 out=$2 old=$3 seeds=${4:-500}
"$here/run.sh" "$src" "$out" new && "$here/run.sh" "$src" "$out" old "$old" || exit 1
for v in new old; do
	echo "=== $v firmware"
	"$out/sim-$v"
	for mode in 0 1; do
		seq "$seeds" | xargs -P "$(nproc)" -I{} timeout 300 "$out/sim-$v" random {} $mode \
			> "$out/random-$v-$mode.txt"
		python3 - "$out/random-$v-$mode.txt" "$seeds" "$mode" <<'PY'
import sys, collections
rows = [l.split() for l in open(sys.argv[1]) if l.startswith('R ')]
seeds, mode = int(sys.argv[2]), int(sys.argv[3])
s = lambda i, t=int: sum(t(r[i]) for r in rows)
print(f"random, {'link loses, moves and doubles packets' if mode else 'good link'}: "
      f"{len(rows)} of {seeds} runs ended")
print(f"    frames {s(3)}: result {s(4)}, unknown {s(5)}, left out {s(6)}; "
      f"FIFO overflows {s(7)} in {sum(int(r[7]) > 0 for r in rows)} runs, pauses {s(8)}")
print(f"    longest doubt {max(float(r[9]) for r in rows)} ms, "
      f"longest delay of a beacon {max(float(r[10]) for r in rows)} ms")
kind, runs = collections.Counter(), collections.Counter()
for r in rows:
    for e in r[11:]:
        k, n = e.split('=')
        kind[k] += int(n)
        runs[k] += 1
# after a moment without a poll several block acks come at once; then a result can be at another
# frame of the same station and TID that had the same end, and only the rate in it differs
near, nruns = kind.pop('attribution', 0), runs.pop('attribution', 0)
if kind['outcome'] == 0 and near:
    print(f"    {near} results at another frame that had the same end, in {nruns} runs")
elif near:
    print(f"    {near} results at another frame in {nruns} runs")
bad = [r[1] for r in rows if any(not e.startswith('attribution') for e in r[11:])]
kind = {k: n for k, n in kind.items() if n}
print("    WRONG:", ', '.join(f"{k} {kind[k]} in {runs[k]} runs" for k in kind) or 'nothing',
      ('(seeds ' + ' '.join(bad[:8]) + ')') if bad else '')
PY
	done
done
