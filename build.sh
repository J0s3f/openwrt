#!/bin/bash
# build.sh : builds the programs and modules for the router into bin/, in WSL
cd "$(dirname "$0")"; . ./config.sh; T=300 inwsl <<'X'
export OPENWRT STAGING_DIR=$OPENWRT/staging_dir; cd $TESTS
make -s -C router CROSS=$(ls $OPENWRT/staging_dir/toolchain-mipsel*/bin/mipsel-openwrt-linux-musl-gcc | sed 's/gcc$//') && bash kernel/build.sh
X
