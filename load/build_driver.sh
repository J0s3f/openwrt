# build_driver.sh PATCH.py NAME: test driver from the built tree plus a patch into load/NAME.ko
cd "$(dirname "$0")/.."; . ./config.sh; T=580 inwsl "$@" <<'X'
S=$(ls -d $OPENWRT/build_dir/target-mipsel*/linux-ramips_rt3883/mac80211-regular/backports-*/drivers/net/wireless/ralink/rt2x00); D=$(mktemp -d); cp $S/*.[ch] $D/
python3 $TESTS/load/$1 $D/rt2800eth.c $D/rt2800lib.c || exit 1
bash $TESTS/kernel/build-rt2x00.sh $D $D/out && cp $D/out/rt2800eth.ko $TESTS/load/$2.ko && cp $D/out/rt2800lib.ko $TESTS/load/$2-lib.ko; rm -rf $D
X
