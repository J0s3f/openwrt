# fetch_log.sh OUT: fetch the log of balog.bin
cd "$(dirname "$0")/.."; . bench/fw.sh
cat <<'X' | timeout 280 bash router.sh
rmmod fwstat 2>/dev/null; insmod /tmp/fwstat.ko ver=1 base=0x00400000 words=2; for k in 1 2 3 4 5 6 7 8; do sleep 1; cat /proc/fwstat >/dev/null 2>&1 && break; done; n=$(cut -d' ' -f1 /proc/fwstat); rmmod fwstat; echo "entries $n"; [ "$n" -gt ${MAXN:-500000} ] && n=${MAXN:-500000}; insmod /tmp/fwstat.ko ver=1 base=0x00400000 words=2 dump=$((2*n+2)); for k in 1 2 3 4 5 6 7 8; do sleep 1; cat /proc/fwstat >/dev/null 2>&1 && break; done; cat /proc/fwdump > /tmp/fwdump.bin; ls -l /tmp/fwdump.bin; rmmod fwstat
X
timeout 120 ssh -T $SSHO root@192.168.1.1 'cat /tmp/fwdump.bin; rm /tmp/fwdump.bin' > $1; ls -l $1
