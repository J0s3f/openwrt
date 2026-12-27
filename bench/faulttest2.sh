# on the router, same driver: warm restarts and chip resets under load
P=/sys/module/rt2800eth/parameters; N="submitted done unknown valid WRONG_FRAME wcid nostart offsets LEFT stale short full alloc wire status starts"
z() { echo 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 > $P/dbg; }
show() { v=$(cat $P/dbg | tr , ' '); set -- $v; for n in $N; do printf '%s=%s ' $n $1; shift; done; echo; }
T() { echo "== $1"; }
I=192.168.77.109; dmesg -c >/dev/null
T "frames with a new start get lost"; z; echo 6 > $P/f_save; /tmp/fw/udpq $I 8 1400 3000; sleep 1; echo "not yet lost: $(cat $P/f_save)"; echo 0 > $P/f_save; show
T "warm restart 5 times under load, 4 categories"; z; (/tmp/fw/udpq $I 24 1400 9000 >/dev/null &)
for i in 1 2 3 4 5; do sleep 4; echo 1 > $P/restart; done; sleep 5; show
dmesg | grep -iE "TEST|rt2800eth|flush|warn|bug" | grep -v mode; dmesg -c >/dev/null
T "chip reset 3 times under load"; z; (/tmp/fw/udpq $I 26 1400 9000 >/dev/null &)
for i in 1 2 3; do sleep 8; echo 2 > $P/restart; done; sleep 7; show
dmesg | grep -iE "TEST|rt2800eth|flush|warn|bug" | grep -v mode; iw dev | grep -c ssid
