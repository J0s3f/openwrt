# on the router, with a driver built with tests/driver/faults.py: lost packets and allocations
P=/sys/module/rt2800eth/parameters; N="submitted done unknown valid WRONG_FRAME wcid nostart offsets LEFT stale short full alloc wire status starts"
z() { echo 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 > $P/dbg; }
show() { v=$(cat $P/dbg | tr , ' '); set -- $v; for n in $N; do printf '%s=%s ' $n $1; shift; done; echo; }
T() { echo "== $1"; }
I=192.168.77.109
T "small frames, 4 access categories"; z; /tmp/fw/udpq $I 5 60 1500; sleep 1; show
T "large frames, 4 access categories"; z; /tmp/fw/udpq $I 5 1400 5000; sleep 1; show
T "every 50th allocation fails"; z; echo 50 > $P/f_alloc; /tmp/fw/udpq $I 5 1400 5000; echo 0 > $P/f_alloc; sleep 1; show
T "every 50th packet to the chip gets lost"; z; echo 50 > $P/f_wire; /tmp/fw/udpq $I 5 1400 5000; echo 0 > $P/f_wire; sleep 1; show
T "every 20th T_STATUS gets lost"; z; echo 20 > $P/f_status; /tmp/fw/udpq $I 5 1400 5000; echo 0 > $P/f_status; sleep 3; show
T "one frame with a new start gets lost, one category"; z; echo 1 > $P/f_save; ping -c 200 -i 0.02 -s 1200 -q $I | tail -2 | head -1; sleep 1; show
dmesg | grep -iE "rt2800eth|rt2x00|TEST|warn|bug" | grep -v mode | tail -8
