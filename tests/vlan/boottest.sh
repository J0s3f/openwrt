# Runs only in the chroot of host.sh: config_generate, then the original
# uci_apply_defaults of /etc/init.d/boot with real errors when it writes.
N=/etc/config/network
bad=0
check() { # text, exit code of the test
	if [ "$2" = 0 ]; then echo "ok | $1"; else echo "WRONG | $1"; bad=1; fi
}
eval "$(sed -n '/^uci_apply_defaults() {/,/^}/p' /etc/init.d/boot)"
mv /etc/uci-defaults /etc/uci-defaults.image
boot() { # one boot with the network scripts of the image and the one to test
	: > /dev/kmsg
	rm -rf /tmp/.uci
	( uci_apply_defaults ) > /tmp/out 2>&1
	left=$(ls /etc/uci-defaults)
	msg=$(cat /dev/kmsg)
	vlans=$(uci show network | grep -c '=switch_vlan')
}
reset_defaults() {
	rm -rf /etc/uci-defaults; mkdir /etc/uci-defaults
	cp /etc/uci-defaults.image/*network* /etc/uci-defaults/
	cp /tmp/05_radio_vlan /etc/uci-defaults/
}

rm -f $N /etc/board.json
/bin/board_detect > /tmp/out 2>&1
/bin/config_generate >> /tmp/out 2>&1
uci show network | sed 's/^/	/'
sh /tmp/vlantest.sh /tmp/05_radio_vlan fresh > /tmp/fresh
sw() { uci -c "$1" show network | grep switch; }
mkdir /tmp/f; cp /tmp/fresh /tmp/f/network
[ "$(sw /etc/config)" = "$(sw /tmp/f)" ]; check "the switch sections of vlantest.sh are those of config_generate" $?
cp $N /tmp/generated

reset_defaults; boot
[ -z "$left$msg" ] && [ $vlans = 3 ]; check "fresh configuration: VLAN added, script removed, no message" $?
echo "	$(/tmp/effect /etc/config verdict)"
uci show network | grep 'switch_vlan\[2\]' | sed 's/^/	/'
md5=$(md5sum < $N); reset_defaults; boot
[ -z "$left$msg" ] && [ "$md5" = "$(md5sum < $N)" ]; check "again: nothing changed, script removed" $?

# a file system that cannot be written
mkdir /tmp/ro; cp /tmp/generated /tmp/ro/network
mount -t tmpfs -o size=64k tmpfs /etc/config; cp /tmp/ro/network $N
mount -o remount,bind,ro /etc/config
reset_defaults; rm /etc/uci-defaults/1*; boot
[ "$left" = 05_radio_vlan ] && [ $vlans = 2 ] && [ -n "$msg" ]; check "read-only: script stays, 2 VLANs, message: $msg" $?
mount -o remount,bind,rw /etc/config; boot
[ -z "$left$msg" ] && [ $vlans = 3 ]; check "next boot, writable: VLAN added, script removed" $?

# no space left: only shown, because uci_file_commit() of libuci does not check
# the write. It reports success and leaves an empty file, for any caller
cp /tmp/ro/network $N
cat /bin/busybox > /etc/config/fill 2> /dev/null
uci -q set network.lan.x=1; uci -q commit network
echo "note | uci alone, no space: commit returns $?, $(wc -c < $N) of $(wc -c < /tmp/ro/network) bytes left in the file"
umount /etc/config

# another board
echo asus,rt-n56u > /tmp/sysinfo/board_name; cp /tmp/generated $N
reset_defaults; rm /etc/uci-defaults/1*; boot
[ -z "$left$msg" ] && [ $vlans = 2 ]; check "another board: nothing" $?
exit $bad
