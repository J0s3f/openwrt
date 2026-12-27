#!/bin/bash
# Runs vlantest.sh (and the boot function) with the real busybox, uci and
# config_generate of a built image, in a private namespace: chroot into a copy
# of the root file system in a tmpfs, the MIPS programs through qemu (binfmt).
# Nothing remains and nothing outside is changed. For Linux or WSL:
#	bash host.sh <05_radio_vlan> [test|boot]
# B is a built OpenWrt tree (only read), S one with the pull request (default: the same).
HERE=$(cd "$(dirname "$0")" && pwd)
export HERE B=${B:-$OPENWRT} S=${S:-$B}
export SCRIPT=$(realpath "${1:-$S/target/linux/ramips/rt3883/base-files/etc/uci-defaults/05_radio_vlan}") MODE=${2:-test}
[ -n "$IN_NS" ] || IN_NS=1 exec unshare -rm bash "$HERE/host.sh" "$SCRIPT" "$MODE"

set -e
R=/srv
mount -t tmpfs tmpfs $R
cp -a "$B"/build_dir/target-mipsel_*/root-ramips/. $R/
mkdir -p $R/tmp/sysinfo $R/tmp/state $R/proc $R/dev
echo asus,rt-n65u > $R/tmp/sysinfo/board_name
echo 'Asus RT-N65U' > $R/tmp/sysinfo/model
touch $R/dev/null; mount --bind /dev/null $R/dev/null
mount --rbind /proc $R/proc
cp "$SCRIPT" $R/tmp/05_radio_vlan
cp "$HERE/vlantest.sh" "$HERE/boottest.sh" $R/tmp/

# what swconfig makes of a configuration
W=$S/package/network/config/swconfig/src
mkdir $R/build
sed 's/return swlib_set_attr(dev, a, &val);/return kernel_set(a, \&val);/' "$W/swlib.c" > $R/build/swlib_test.c
grep -q 'return kernel_set' $R/build/swlib_test.c
STAGING_DIR=$(echo "$B"/staging_dir/target-mipsel_*_musl); export STAGING_DIR
"$B"/staging_dir/toolchain-mipsel_*/bin/mipsel-openwrt-linux-musl-gcc -O1 -w -D_GNU_SOURCE \
	-I$R/build -I"$W" -I"$S/target/linux/generic/files/include/uapi" \
	-I"$STAGING_DIR/usr/include" -I"$STAGING_DIR/usr/include/libnl-tiny" \
	-o $R/tmp/effect "$HERE/effect.c" -L"$STAGING_DIR/usr/lib" -Wl,-rpath-link,"$STAGING_DIR/usr/lib" -luci -lubox -lnl-tiny

export PATH=/usr/sbin:/usr/bin:/sbin:/bin
case $MODE in
test) exec chroot $R /bin/ash -c 'printf "config interface lan\n" > /etc/config/network; EFFECT=/tmp/effect exec ash /tmp/vlantest.sh /tmp/05_radio_vlan' ;;
boot) exec chroot $R /bin/ash /tmp/boottest.sh ;;
esac
