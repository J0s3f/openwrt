# TEST ONLY: runs on the router, with a driver from faults.py in $D (see "how to use" below).
#
#   router.sh clones | mtu | link | firmware      one or more cases; "link" and "firmware" interrupt the connections
#
# how to use, on the PC in the main folder:
#   1. bash tests/driver/build.sh SOURCES builds/f2 in WSL builds the modules; add rt3352-radio-1.bin there,
#      and a firmware built with INIC_VERSION 2 as version2.bin
#   2. bash bench/load_driver.sh builds/f2             
#   3. copy bin/fwstat.ko, bin/udpq (to /tmp/fw/) and this file to /tmp
#   4. (setsid sh /tmp/router.sh clones > /tmp/log 2>&1 < /dev/null &)   and read /tmp/log later
# Every check prints ok or FAIL, the last line has the number of failures.
D=${D:-/tmp/new}; P=${P:-/sys/module/rt2800eth/parameters}; I=${I:-192.168.77.109}; U=${U:-/tmp/fw/udpq}; E=${E:-eth0}
FP=/sys/module/firmware_class/parameters/path; FW=rt3352-radio-1.bin; bad=0
N="submitted done left offset held sent old spoiled held_valid valid unknown living copy nomem ops large"
say() { echo "== $(cut -d' ' -f1 /proc/uptime) $*"; }
clear_() { echo 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0 > $P/own; }
get() { i=1; for n in $N; do [ $n = $1 ] && break; i=$((i+1)); done; cut -d, -f$i $P/own; }
show() { v=$(tr , ' ' < $P/own); set -- $v; for n in $N; do printf '%s=%s ' $n $1; shift; done; echo; cat $P/state; }
check() { if [ $2 $3 $4 ]; then echo "ok    $1"; else echo "FAIL  $1: $2 $3 $4"; bad=$((bad+1)); fi; }
state() { tr ' ' '\n' < $P/state | sed -n "s/^$1=//p"; }
# "wifi up" and a restart end the DHCP server of the test network; the station has to come back by itself (see hold.sh)
alive() { for k in $(seq 40); do [ $((k % 12)) = 3 ] && { /etc/init.d/dnsmasq restart; /etc/init.d/firewall reload; } >/dev/null 2>&1; [ "$(state running)" = 1 ] && [ "$(state dead)" = 0 ] && ping -c 1 -W 1 -q $I >/dev/null 2>&1 && break; sleep 1; done; check "the radio works and the station answers" "$k" -lt 40; }
always() { show; check "no packet of the link was changed" $(get spoiled) -eq 0; check "no frame left in the queues" $(get left) -eq 0
	check "nothing saved that was not put back" $(get offset) -eq 0; check "no result for a packet that is still held" $(get held_valid) -eq 0
	check "all frames came back" $(( $(get submitted) - $(get done) )) -lt 20; }
load() { ($U $I $1 1400 5000 >/dev/null 2>&1 &); }
off() { for x in f_hold f_drop f_unclone f_ops f_mtu f_test f_ctrl; do echo 0 > $P/$x; done; }
kl() { dmesg -c | grep -iE "TEST|rt2800eth|rt2x00|warn|bug|oops" | grep -v mode | tail -${1:-12}; }

clones() {
	say "skip: later frames overtake every 50th packet"; off; clear_; echo 50 > $P/f_hold_ms; echo 50 > $P/f_hold; load 6; sleep 7; off; sleep 3
	always; check "packets were held" $(get held) -gt 0; check "frames were copied" $(get copy) -gt 0
	say "the same without memory for every 3rd copy"; clear_; echo 50 > $P/f_hold; echo 3 > $P/f_unclone; load 6; sleep 7; off; sleep 3; always; check "copies failed" $(get nomem) -gt 0
	say "timeout: all packets are held for 4 s, frames are given up after 2 s"; clear_; echo 4000 > $P/f_hold_ms; echo 1 > $P/f_hold; load 2; sleep 3; echo 0 > $P/f_hold; sleep 6; always; check "frames were copied" $(get copy) -gt 0; alive
	say "wifi down with held packets, 3 times"; clear_; echo 3000 > $P/f_hold_ms
	for i in 1 2 3; do echo 5 > $P/f_hold; load 3; sleep 1; wifi down; sleep 1; echo 0 > $P/f_hold; (wifi up >/dev/null 2>&1 &); sleep 12; done; always; check "frames were copied" $(get copy) -gt 0; alive
	say "the radio starts again 5 times, the held packets are sent after it"; clear_; echo 1500 > $P/f_hold_ms; echo 5 > $P/f_hold; load 22; for i in 1 2 3 4 5; do sleep 4; echo 1 > $P/restart; done; sleep 4; off; sleep 4; always; check "old packets were sent" $(get old) -gt 0; alive
	say "chip reset 3 times"; clear_; echo 5 > $P/f_hold; echo 4 > $P/f_unclone; load 26; for i in 1 2 3; do sleep 8; echo 2 > $P/restart; done; sleep 8; off; sleep 4; always; check "frames were copied" $(get copy) -gt 0; alive
	say "the link is busy for every 5th request"; clear_; echo 5 > $P/f_ops; load 10; sleep 12; off; always; check "requests met a busy link" $(get ops) -gt 0; alive
	kl 20
}

ctrl() { rmmod fwstat 2>/dev/null; insmod /tmp/fwstat.ko ver=1 base=0x1f000000 words=1; for k in 1 2 3 4 5 6; do sleep 1; c=$(cat /proc/fwstat 2>/dev/null); [ -n "$c" ] && break; done; rmmod fwstat; echo ${c:-0}; }
# both sides use large packets ($1 = 1) or none does
both() { sleep 3; cat $P/state; check "driver: large" "$(state large)" -eq $1; check "chip: FW_CTRL" $(ctrl) -eq $((1 + 2 * $1)); a=$(get large); lose; b=$(( $(get large) - a )); if [ $1 = 1 ]; then check "large packets are sent" $b -gt 0; else check "no large packets are sent" $b -eq 0; fi; }
# frames to the station around the limit; the other way needs an upload from the PC
lose() { l=0; for s in 1440 1452 1460 1472; do r=$(ping -c 3 -W 1 -s $s -q $I | sed -n 's/.* \([0-9]*\)% packet loss.*/\1/p'); [ "${r:-100}" -gt 10 ] && { l=$((l+1)); echo "      size $s: ${r:-100} % lost"; }; done; check "sizes with losses" $l -eq 0; }
rate() { w=$(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}' | head -1); set -- $(sed -n "s/^ *$w: *//p" /proc/net/dev); r=$1; t=$9; sleep 4; set -- $(sed -n "s/^ *$w: *//p" /proc/net/dev); echo "      from the station $(( ($1 - r) / 500000 )) Mbit/s, to the station $(( ($9 - t) / 500000 )) Mbit/s"; }
mtu() {
	off; clear_
	say "at the start"; ip link set $E mtu 1518; both 1; rate
	for i in 1 2; do say "MTU 1500"; ip link set $E mtu 1500; both 0; rate; say "MTU 1518"; ip link set $E mtu 1518; both 1; rate; done
	say "10 changes in a row"; for i in 1 2 3 4 5; do ip link set $E mtu 1500; ip link set $E mtu 1518; done; both 1; rate
	say "a change that is refused"; echo 1 > $P/f_mtu; ip link set $E mtu 1500; check "the MTU" $(cat /sys/class/net/$E/mtu) -eq 1518; both 1
	say "the link does not pass large packets"; ip link set $E mtu 1500; sleep 2; echo 1 > $P/f_test; ip link set $E mtu 1518; both 0; ip link set $E mtu 1500; sleep 1; ip link set $E mtu 1518; both 1
	say "the chip does not answer, so it starts again"; echo 1 > $P/f_ctrl; ip link set $E mtu 1500; sleep 15; alive; both 0; ip link set $E mtu 1518; both 1
	say "restart of the radio with each MTU"; ip link set $E mtu 1500; sleep 1; echo 1 > $P/restart; sleep 6; alive; both 0; ip link set $E mtu 1518; echo 1 > $P/restart; sleep 6; alive; both 1
	kl 20
}
link() {
	off; clear_
	say "another MTU while the link is down"; ip link set $E down; ip link set $E mtu 1500; ip link set $E up; sleep 12; alive; both 0
	ip link set $E down; ip link set $E mtu 1518; ip link set $E up; sleep 12; alive; both 1
	say "wifi down, another MTU, wifi up"; wifi down; sleep 2; ip link set $E mtu 1500; sleep 2; check "driver: large" "$(state large)" -eq 0; (wifi up >/dev/null 2>&1 &); sleep 12; alive; both 0; ip link set $E mtu 1518; both 1
	say "unload with held packets"; echo 2000 > $P/f_hold_ms; echo 3 > $P/f_hold; load 5; sleep 2; rmmod rt2800eth; check "unloaded" $? -eq 0; kl; echo "      MTU after the unload: $(cat /sys/class/net/$E/mtu), 1500 if nobody has changed it before the driver came"
	insmod $D/rt2800eth.ko; sleep 12; (wifi up >/dev/null 2>&1 &); sleep 12; alive; kl
}

# $1: file or nothing, $2: message that has to come exactly once in 30 s
try() { rm -f /tmp/f2/*; [ -n "$1" ] && cp $1 /tmp/f2/$FW; dmesg -c >/dev/null; insmod $D/rt2800eth.ko; sleep 30; dmesg | grep rt2800eth; check "messages: $2" $(dmesg | grep -c "$2") -eq 1
	cp $GOOD /tmp/f2/$FW; for k in $(seq 40); do dmesg | grep -q "RF chipset" && break; sleep 1; done; check "with the right file it runs without a reload" $k -lt 40; }
firmware() {
	for f in $D/$FW /lib/firmware/$FW; do [ -e $f ] && GOOD=$f && break; done; [ -n "$GOOD" ] && [ -e $D/version2.bin ] || { echo "FAIL  no $FW or no version2.bin"; bad=$((bad+1)); return; }
	cp $GOOD /tmp/good.bin; GOOD=/tmp/good.bin; old=$(cat $FP); mkdir -p /tmp/f2 /tmp/f2empty; echo -n /tmp/f2 > $FP; mount --bind /tmp/f2empty /lib/firmware
	wifi down; sleep 2; rmmod rt2800eth; say "no firmware file"; try "" "cannot load the firmware file $FW"
	rmmod rt2800eth; say "a firmware with protocol version 2"; try $D/version2.bin "the firmware has protocol version 2, this driver needs 1"
	umount /lib/firmware; if [ -n "$old" ]; then echo -n "$old" > $FP; else echo -n ' ' > $FP; fi
	(wifi up >/dev/null 2>&1 &); sleep 12; alive
}
for c in "$@"; do case $c in clones|mtu|link|firmware) dmesg -c >/dev/null; $c;; *) echo "clones, mtu, link or firmware?"; exit 1;; esac; done
echo "END, $bad failures"
