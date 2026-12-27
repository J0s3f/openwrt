# prof3.sh down|up : profile during a transfer (router -> client)
cd "$(dirname "$0")/.."; . bench/fw.sh
timeout 10 ssh -T $SSHO root@192.168.1.1 'cat > /tmp/epcprof.ko' < bin/epcprof.ko
(python speed.py 192.168.77.109 9 $1 &); sleep 2
echo 'insmod /tmp/epcprof.ko; sleep 5; cat /proc/epcprof; cat /proc/modules > /tmp/mods; rmmod epcprof' | timeout 20 bash router.sh > bench/prof/prof.txt
echo 'cat /tmp/mods' | timeout 10 bash router.sh > bench/prof/mods.txt
bash bench/prof/eval.sh flat
