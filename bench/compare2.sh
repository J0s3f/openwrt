#!/bin/bash
# own -> vendor -> own, 3x up/down each and a capture during the upload
bash bench/both.sh NAPI-a 3; bash bench/air.sh n1 up
timeout 60 bash router.sh < vendor/on.sh | tail -1; timeout 15 bash router.sh < vendor/vlan.sh; sleep 12
for i in 1 2 3 4 5 6; do echo 'touch /tmp/vlan-ok; tail -1 /tmp/fw/inicd.log' | timeout 10 bash router.sh && break; sleep 3; done
bash bench/both.sh ORIGINAL-a 3; bash bench/air.sh o1 up; bash bench/air.sh o2 up
bash router.sh < vendor/vlan_undo.sh; sleep 13; for i in 1 2 3 4 5 6; do echo 'touch /tmp/vlan-ok' | timeout 10 bash router.sh && break; sleep 3; done
bash bench/load_driver.sh new | grep -c ssid; bash bench/both.sh NAPI-b 3; bash bench/air.sh n2 up; echo END
