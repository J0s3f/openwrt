# eval.sh flat|groups|modules|alignment : evaluates bench/prof/prof.txt with the symbols of the built tree
cd "$(dirname "$0")/../.."; . ./config.sh; T=60 inwsl $1 <<'X'
cd $TESTS/bench/prof; B=$(ls -d $OPENWRT/build_dir/target-mipsel*/linux-ramips_rt3883); K=$(ls -d $B/linux-[0-9]* | grep -v patch | head -1); P=$(ls $OPENWRT/staging_dir/toolchain-*/bin/mipsel-openwrt-linux-musl-nm | head -1)
case $1 in flat|groups) python3 $1.py ${P%nm} mods.txt $K/System.map $B/mac80211-regular < prof.txt;; *) python3 $1.py $P mods.txt $K/System.map $K $B/mac80211-regular < prof.txt | cut -c1-3000;; esac
X
