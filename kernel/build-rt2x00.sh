#!/bin/bash
# build-rt2x00.sh SOURCES OUT [PATCH.py...] : builds the rt2x00 modules from other sources (Linux or WSL)
# SOURCES is a directory with rt2800eth.c and the rest; the scripts change a copy. The tree in OPENWRT is not touched.
set -e; O=${OPENWRT:?set OPENWRT to a built OpenWrt tree}; S=$(cd "$1"; pwd); mkdir -p "$2"; Z=$(cd "$2"; pwd); shift 2
L=$(ls -d $O/build_dir/target-mipsel*/linux-ramips_rt3883); K=$(ls -d $L/linux-[0-9]* | grep -v patch | head -1); V=$(basename $K); V=${V#linux-}
W=${WORK:-$HOME/.cache/rt2x00-test}; BP=$W/$(basename $(ls -d $L/mac80211-regular/backports-*)); X=$BP/drivers/net/wireless/ralink/rt2x00
[ -d $BP ] || { mkdir -p $W; cp -a $L/mac80211-regular/backports-* $W/; }
cp $S/*.[ch] $X/; for p in "$@"; do python3 "$p" $X; done
export STAGING_DIR=$O/staging_dir PATH=$(ls -d $O/staging_dir/toolchain-mipsel*/bin | head -1):$O/staging_dir/host/bin:$PATH
make -j$(nproc) -C $BP ARCH=mips CROSS_COMPILE=mipsel-openwrt-linux-musl- KCFLAGS=-fno-caller-saves KERNELRELEASE=$V KLIB_BUILD=$K KLIB=/lib/modules/$V MODPROBE=true CONFIG_SHELL=bash \
	KBUILD_EXTRA_SYMBOLS="$(ls $L/symvers/*.symvers | tr '\n' ' ')" CFLAGS_MODULE="-I$BP/include" KBUILD_LDFLAGS_MODULE_PREREQ= modules > $W/log 2>&1 || { tail -30 $W/log; exit 1; }
grep -iE "warning|error" $W/log | grep -v "missing MODULE_DESC" || echo "no warnings"
for m in rt2x00lib rt2x00mmio rt2800lib rt2800mmio rt2800soc rt2800eth; do mipsel-openwrt-linux-musl-strip -g -o $Z/$m.ko $X/$m.ko; done; ls -l $Z
