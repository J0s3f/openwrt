#!/bin/bash
# one.sh DIR MODE SECONDS : one scenario with fakechip.py, inside its own network namespace, e.g.
# unshare -rn bash one.sh . lossy 25   (modes: ok lossy dead corrupt hbloss spoof relink); DIR has fakechip.py and inicd for this PC
T=$1; M=$2; S=$3; FW=$(realpath "${FW:-$T/../rt3352-inic.bin}"); D=$(mktemp -d); cd $T
ip link add b0 type veth peer name b1; ip link add l0 type veth peer name l1
for i in b0 b1 l0 l1; do ip link set $i up; done
LAN=l0
if [ $M = relink ]; then
  LAN=br0; mk() { ip link add br0 type bridge; ip link set l0 master br0; ip link set br0 up; }; mk
  ( sleep 6; ip link del br0; sleep 1; mk ) &
fi
echo 0 >$D/gpio; echo boot >$D/vlan
printf '#!/bin/sh\necho $1 >%s/vlan\n' $D >$D/hook; chmod +x $D/hook
printf 'Default\nSSID1=Test\nAuthMode=WPA2PSK\nWPAPSK1=dummy-key\n' >$D/prof; for i in $(seq 90); do echo "Filler$i=0" >>$D/prof; done
head -c 512 /dev/urandom >$D/eeprom
python3 fakechip.py b1 l1 $D $M $S & C=$!
timeout $((S+5)) ./inicd -b b0 -r $LAN -f $FW -p $D/prof -e $D/eeprom -g $D/gpio -k $D/hook >$D/log 2>&1 & I=$!
wait $C 2>/dev/null; kill $(pgrep -P $I) 2>/dev/null; wait $I
F=no; cmp -s $D/fw.out $FW && F=yes
E=no; cmp -s <(tail -c 512 $D/prof.out 2>/dev/null) $D/eeprom && E=yes
echo "== $M: $(cat $D/result.json) fw_identical=$F eeprom_identical=$E reset_at_end=$(cat $D/gpio) vlan_at_end=$(cat $D/vlan)"
grep -vE 'reset released|boot ROM found|^firmware "' $D/log | uniq -c | head -12
rm -rf $D
