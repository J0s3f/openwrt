#!/bin/bash
# build.sh [MODULE...] : builds the test modules (Linux or WSL); OPENWRT is a built tree for ramips/rt3883
cd "$(dirname "$0")"; O=${OPENWRT:?set OPENWRT to a built OpenWrt tree}
K=$(ls -d $O/build_dir/target-mipsel*/linux-ramips_rt3883/linux-[0-9]* | grep -v patch | head -1)
export STAGING_DIR=$O/staging_dir PATH=$(ls -d $O/staging_dir/toolchain-mipsel*/bin | head -1):$O/staging_dir/host/bin:$PATH; mkdir -p ../bin
for m in ${*:-inicmeas epcprof n65mtu txlen vlanoff fwstat rxtest txtest}; do
	make -s -C $K M=$PWD/$m ARCH=mips CROSS_COMPILE=mipsel-openwrt-linux-musl- modules || exit 1
	mipsel-openwrt-linux-musl-strip -g -o ../bin/$m.ko $m/$m.ko
	make -s -C $K M=$PWD/$m ARCH=mips CROSS_COMPILE=mipsel-openwrt-linux-musl- clean
done; ls -l ../bin/*.ko
