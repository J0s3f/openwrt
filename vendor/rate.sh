# rate.sh MODE MCS: vendor firmware with a fixed rate (CCK 1 = 2 Mbit/s, OFDM 0 = 6 Mbit/s, HT 33 = automatic)
cd "$(dirname "$0")/.."; cat <<X | timeout 50 bash router.sh
cd /tmp/fw; killall inicd; sleep 1; sed -i "/^FixedTxMode=/d; s/^HT_MCS=.*/HT_MCS=$2/" profile; [ $1 = HT ] || echo "FixedTxMode=$1" >> profile
(./inicd -b eth0.1 -r eth0.1 -f rt3352-inic.bin -p profile -e eeprom -g /sys/class/gpio/gpio513/value > inicd.log 2>&1 </dev/null &)
for i in \$(seq 20); do sleep 1; grep -q 'is up' inicd.log && break; done; tail -1 inicd.log; grep -E "^HT_MCS|^FixedTx" profile | tr '\n' ' '
X
