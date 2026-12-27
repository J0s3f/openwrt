# runs on the router without a connection, see start.sh; reboots after 5 minutes if nobody stops it
# V: new (default) or prev. "prev" is the driver before the fix and has to show WRONG for 1500-1518-2048.
D=$(basename $(ls -d /sys/bus/platform/drivers/mtk_soc_eth/*.ethernet)); B=/sys/bus/platform/drivers; v=${V:-new}; P=/sys/module/eth_$v/parameters; bad=0
(sleep 290; echo b > /proc/sysrq-trigger; reboot -f) & echo $! > /tmp/ethdog
say() { echo "$(cut -d' ' -f1 /proc/uptime) $*"; sync; }
# reg() empties the kernel log, so keep everything in a file until it is shown
kl() { dmesg -c >> /tmp/ethmsg; grep -E "TEST|mtk_soc|rt2800eth|eth0|warn|WARN|BUG|Oops|memory" /tmp/ethmsg | grep -v "TEST mtu\|br-lan\|mode\|link up\|link down\|resetting frame" | cut -c1-190; : > /tmp/ethmsg; }
stand() { for i in dbg_maps dbg_wrong dbg_unknown dbg_left; do printf '%s=%s ' $i $(cat $P/$i); done; echo "mtu=$(cat /sys/class/net/eth0/mtu) up=$(( $(cat /sys/class/net/eth0/flags) & 1 ))"; }
lan() { for i in $(seq 8); do ping -c 1 -W 1 -q 192.168.1.11 >/dev/null && break; done; r=$(ping -c 3 -W 1 -q 192.168.1.11 | grep -o '[0-9]* packets received'); [ "$r" = "3 packets received" ] || bad=$((bad+1)); say "lan: $r"; }
# the register and the buffers, compared with what the MTU asks for; the length does not matter while jumbo frames are off
reg() {
	dmesg -c >> /tmp/ethmsg; echo 2 > $P/cmd; l=$(dmesg | grep "TEST mtu"); f=${l##*FWD }; f=${f%% *}; b=${l##*buffers }; b=${b%% *}; m=$(cat /sys/class/net/eth0/mtu); r=WRONG
	case "$m $f $b" in "1500 "?"0710000 1566"|"1518 20790000 3774"|"2048 30790000 3774") r=ok;; esac
	[ $r = ok ] || bad=$((bad+1)); printf ' %s[%s %s %s]' $m $f $b $r
}
up() { ip link set eth0 up; }
down() { ip link set eth0 down; }
reset() { echo 1 > $P/f_busy; echo 1 > $P/cmd; }
# seq live|down MTU... : from 1500, every step alone, then a reset of the engine
seqm() {
	w=$1; shift; ip link set eth0 mtu 1500; printf '%s %-4s 1500 ->' "$(cut -d' ' -f1 /proc/uptime)" $w
	for m in $*; do [ $w = down ] && down; ip link set eth0 mtu $m || bad=$((bad+1)); [ $w = down ] && up; reg; done
	printf ' reset ->'; reset; reg; echo; sync
}
# all steps while it is down, and the engine was reset when it stopped
seqd() {
	ip link set eth0 mtu 1500; echo 1 > $P/f_busy; down; printf '%s all steps down, after a reset:' "$(cut -d' ' -f1 /proc/uptime)"
	for m in $*; do ip link set eth0 mtu $m || bad=$((bad+1)); printf ' %s' $m; done; up; printf ' ->'; reg; echo; sync
}
dmesg -c >/dev/null; : > /tmp/ethmsg; wifi down; sleep 2; rmmod inicmeas; rmmod rt2800eth; /etc/init.d/network stop; sleep 3; echo $D > $B/mtk_soc_eth/unbind; say "built-in driver is gone: $(ls /sys/class/net | grep -c '^eth0$')"
say "===== $v driver"
if insmod /tmp/eth_$v.ko; then
	sleep 1; /etc/init.d/network start >/dev/null 2>&1; sleep 14; lan
	say "--- the ways to an MTU"
	for w in live down; do seqm $w 2048; seqm $w 1518 2048; seqm $w 2048 1518 1500 1518; seqm $w 2048 1500; done
	seqd 2048; seqd 1518 2048; seqd 2048 1518 1500 1518; seqd 2048 1500
	kl; stand; lan
	say "--- the buffers get smaller under load, five times"; (/tmp/fw/udpq 192.168.1.11 12 1400 5000 >/dev/null 2>&1 &); sleep 1
	for i in 1 2 3 4 5; do ip link set eth0 mtu 2048; sleep 1; ip link set eth0 mtu 1500; sleep 1; done; sleep 2; kl; stand; lan
	say "--- no memory for the large buffers, then for both"; echo 1 > $P/f_rx; ip link set eth0 mtu 2048; reg; echo; echo 2 > $P/f_rx; ip link set eth0 mtu 2048; stand; up; reg; echo; lan
	if [ $v = new ]; then
		say "--- the work of a TX timeout comes after the device was closed"; down; echo 1 > $P/cmd; l=$(cat $P/dbg_left); [ "$l" = 0 ] || bad=$((bad+1)); say "buffers of the closed device: $l (0)"; up; say "up again rc=$?"; lan
	fi
	ip link set eth0 mtu 1518; insmod /tmp/new/rt2800eth.ko; for i in $(seq 30); do sleep 1; dmesg | grep -q "RF chipset 000c" && break; done
	say "--- with the radio"; for m in 2048 1518; do ip link set eth0 mtu $m; sleep 2; reg; done; echo; say "radio not answering: $(cat /tmp/ethmsg | grep -c 'does not answer')"
	kl; stand; [ $(cat $P/dbg_wrong) = 0 ] && [ $(cat $P/dbg_unknown) = 0 ] || bad=$((bad+1))
	rmmod rt2800eth; /etc/init.d/network stop; sleep 3; rmmod eth_$v; kl
else say "does not load"; bad=1; fi
echo $D > $B/mtk_soc_eth/bind; sleep 1; /etc/init.d/network start >/dev/null 2>&1; sleep 14; insmod /tmp/new/rt2800eth.ko; sleep 10; (wifi up >/dev/null 2>&1 &); sleep 12; kl; say "wrong: $bad"; say "END"
kill $(cat /tmp/ethdog)
