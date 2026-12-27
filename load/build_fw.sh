# build_fw.sh NAME [patch.py ...]: builds a test firmware from the tree into load/NAME.bin
cd "$(dirname "$0")/.."; . ./config.sh; T=200 inwsl "$@" <<'X'
N=$1; shift; T=$(mktemp -d); cp -r $OPENWRT/package/firmware/rt3352-radio/src/. $T; cd $T
for p in "$@"; do python3 $TESTS/load/$p main.c || exit 1; done
export STAGING_DIR=$OPENWRT/staging_dir; B=$(ls -d $STAGING_DIR/toolchain-mipsel*/bin)
make -s CROSS=$B/mipsel-openwrt-linux-musl- VERSION=$N || exit 1
$B/mipsel-openwrt-linux-musl-nm fw.elf | grep -E " __end| __stack_top"; ls -l rt3352-radio-*.bin; cp rt3352-radio-1.bin $TESTS/load/$N.bin; rm -rf $T
X
