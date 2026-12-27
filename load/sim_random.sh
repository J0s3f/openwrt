# sim_random.sh OLD_REV [SEEDS]: random tests of the simulation for the firmware in the tree and in an older revision
cd "$(dirname "$0")/.."; . ./config.sh; T=3000 inwsl "$@" <<'X'
F=package/firmware/rt3352-radio/src; T=$(mktemp -d); git -C $OPENWRT show ${1:?older revision}:$F/main.c > $T/prev.c && bash $TESTS/tests/firmware/all.sh $OPENWRT/$F $T/out $T/prev.c ${2:-500} 2>&1; rm -rf $T
X
