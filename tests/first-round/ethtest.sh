# runs on the router without a connection, see /tmp/ethlog; reboots after 5 minutes if nobody stops it
D=$(basename $(ls -d /sys/bus/platform/drivers/mtk_soc_eth/*.ethernet)); B=/sys/bus/platform/drivers
(sleep 280; echo b > /proc/sysrq-trigger; reboot -f) & echo $! > /tmp/ethdog
say() { echo "$(cut -d' ' -f1 /proc/uptime) $*"; sync; }
kl() { dmesg -c | grep -E "TEST|mtk_soc|rt2800eth|eth0|warn|WARN|BUG|Oops|memory" | grep -v "br-lan\|mode" | cut -c1-190; }
stand() { for i in dbg_maps dbg_wrong dbg_unknown dbg_left; do printf '%s=%s ' $i $(cat $P/$i); done; echo "mtu=$(cat /sys/class/net/eth0/mtu) up=$(( $(cat /sys/class/net/eth0/flags) & 1 ))"; }
lan() { ping -c 3 -W 1 -q 192.168.1.11 | grep -o '[0-9]* packets received'; }
radio() { iw dev $(iw dev | awk '/Interface/{i=$2} /OPEN/{print i}' | head -1) station dump >/dev/null 2>&1; echo "radio: $(iw dev | grep -c ssid) networks, not answering $(dmesg | grep -c 'does not answer')"; }
mtu() { ip link set eth0 mtu $1 2>&1; say "mtu $1 rc=$? now $(cat /sys/class/net/eth0/mtu)"; }
dmesg -c >/dev/null; wifi down; sleep 2; rmmod inicmeas; rmmod rt2800eth; /etc/init.d/network stop; sleep 3; echo $D > $B/mtk_soc_eth/unbind; say "built-in driver is gone: $(ls /sys/class/net | grep -c '^eth0$')"
for v in ${V:-new}; do
	say "===== $v driver"; insmod /tmp/eth_$v.ko || { say "does not load"; break; }; P=/sys/module/eth_$v/parameters
	sleep 1; /etc/init.d/network start >/dev/null 2>&1; sleep 14; ip addr show br-lan | grep -o 'inet [0-9.]*'; lan
	insmod /tmp/new/rt2800eth.ko; for i in $(seq 30); do sleep 1; dmesg | grep -q "RF chipset 000c" && break; done; (wifi up >/dev/null 2>&1 &); sleep 12; kl; radio; stand; echo 2 > $P/cmd; kl
	say "--- MTU there and back twice under load"; (/tmp/fw/udpq 192.168.1.11 12 1400 5000 >/dev/null 2>&1 &); sleep 1
	mtu 1500; sleep 2; mtu 1518; sleep 2; mtu 1500; sleep 2; mtu 1518; sleep 4; kl; stand; lan
	if [ $v = new ]; then
		say "--- no memory for the new buffers"; echo 1 > $P/f_rx; mtu 1500; kl; stand; lan
		say "--- not for the old ones either"; echo 2 > $P/f_rx; mtu 1500; kl; stand; ip link set eth0 up; say "up again rc=$?"; sleep 3; stand; lan
	fi
	say "--- the engine gets a reset"; echo 2 > $P/cmd; echo 1 > $P/f_busy; echo 1 > $P/cmd; echo 2 > $P/cmd; sleep 8; kl; stand; lan; radio
	wifi down; sleep 2; rmmod rt2800eth; /etc/init.d/network stop; sleep 3; rmmod eth_$v; say "unloaded, buffers not returned: $(dmesg | grep -c nothing)"; kl
done
echo $D > $B/mtk_soc_eth/bind; sleep 1; /etc/init.d/network start >/dev/null 2>&1; sleep 14; insmod /tmp/new/rt2800eth.ko; sleep 10; (wifi up >/dev/null 2>&1 &); sleep 12; lan; kl; radio; say "END"
kill $(cat /tmp/ethdog)
