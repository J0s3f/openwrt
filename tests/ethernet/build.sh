# Builds eth_new.ko (NEW) and eth_prev.ko (PREV, before the fix) for the test on the router.
# Run in Git Bash: REPO=checkout [NEW=rev] [PREV=rev] bash tests/ethernet/build.sh
set -e; . "$(dirname "$0")/../../config.sh"
H=$(cd "$(dirname "$0")" && pwd); R=target/linux/ramips/files/drivers/net/ethernet/ralink
for v in new prev; do
	[ $v = new ] && c=${NEW:-r2-ethernet} || c=${PREV:-rt-n65u-2g-review2}
	rm -rf "$H/src_$v"; mkdir -p "$H/src_$v"
	git -C "${REPO:?set REPO to a checkout of the pull request}" archive $c $R | tar -x -C "$H/src_$v" --strip-components=8
	echo "$v = $(git -C "$REPO" log -1 --format='%h %s' $c)"
done
W=$(wslp "$H")
{ echo "H='$W'"; cat <<'X'
O=$OPENWRT; export PATH=$(ls -d $O/staging_dir/toolchain-*/bin):$O/staging_dir/host/bin:/usr/bin:/bin STAGING_DIR=$O/staging_dir
K=$(ls -d $O/build_dir/target-mipsel_74kc_musl/linux-ramips_rt3883/linux-6.18*/ | head -1); rc=0
for v in new prev; do
	T=~/.cache/eth-test/$v; rm -rf $T; mkdir -p $T; cp $H/src_$v/* $T/; rm -f $T/Kconfig
	echo "obj-m := eth_$v.o
eth_$v-y := mtk_eth_soc.o ethtool.o mdio.o mdio_rt2880.o soc_rt3883.o" > $T/Makefile
	# first without the test code, so that a warning is one of the driver
	make -C $K M=$T W=1 KCFLAGS=-Wno-missing-include-dirs ARCH=mips CROSS_COMPILE=mipsel-openwrt-linux-musl- modules > $T/plain.log 2>&1; echo "$v plain rc=$? warnings=$(grep -c 'warning:' $T/plain.log)"
	python3 $H/switches.py $T $v || exit 1
	make -C $K M=$T ARCH=mips CROSS_COMPILE=mipsel-openwrt-linux-musl- modules > $T/test.log 2>&1; r=$?; echo "$v test rc=$r warnings=$(grep -c 'warning:' $T/test.log)"
	grep -hE "error|warning:|undefined" $T/plain.log $T/test.log | sort -u | head -20; [ $r = 0 ] || exit 1
	mipsel-openwrt-linux-musl-strip -g $T/eth_$v.ko && cp $T/eth_$v.ko $H/
done
ls -l $H/eth_*.ko | awk '{print $5,$9}'
X
} | T=600 inwsl
