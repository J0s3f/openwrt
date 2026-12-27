# Run in Git Bash in the folder with router.sh: bash tests/ethernet/start.sh new|prev
# The radio modules come from RADIO (default builds/rv1).
T=tests/ethernet; v=${1:-new}
. bench/fw.sh; helpers; bash bench/load_driver.sh ${RADIO:-builds/rv1} 2>&1 | grep -c ssid
timeout 20 ssh $SSHO root@192.168.1.1 "cat > /tmp/eth_$v.ko" < $T/eth_$v.ko
timeout 20 ssh $SSHO root@192.168.1.1 "cat > /tmp/ethtest.sh" < $T/ethtest.sh
timeout 20 ssh $SSHO root@192.168.1.1 "cat > /tmp/fw/udpq" < bin/udpq
echo "chmod 755 /tmp/fw/udpq; rm -f /root/ethlog /root/ethdmesg; (V='$v' setsid sh /tmp/ethtest.sh > /root/ethlog 2>&1 < /dev/null &); (setsid sh -c 'for i in \$(seq 120); do dmesg | tail -40 > /root/ethdmesg.n; mv /root/ethdmesg.n /root/ethdmesg; sync; sleep 2; done' >/dev/null 2>&1 </dev/null &); sleep 1; echo started" | timeout 15 bash router.sh
for i in $(seq 50); do sleep 7; r=$(echo "tail -1 /root/ethlog; cut -d. -f1 /proc/uptime" | timeout 8 bash router.sh 2>/dev/null | tr '\n' ' '); case "$r" in *END*) break;; esac; u=${r% }; u=${u##* }; [ -n "$u" ] && [ "$u" -lt 60 ] && { echo "it has rebooted"; break; }; done; echo "waited $((i*7)) s"
echo "cat /root/ethlog; uptime; echo ==== dmesg; cat /root/ethdmesg" | timeout 20 bash router.sh
