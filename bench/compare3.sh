#!/bin/bash
# vendor / own in turns, 4x down/up each
vendor() { timeout 60 bash router.sh < vendor/on.sh | tail -1; timeout 15 bash router.sh < vendor/vlan.sh; sleep 12
 for i in 1 2 3 4 5 6; do echo 'touch /tmp/vlan-ok' | timeout 10 bash router.sh && break; sleep 3; done; }
own() { bash router.sh < vendor/vlan_undo.sh; sleep 13; for i in 1 2 3 4 5 6; do echo 'touch /tmp/vlan-ok' | timeout 10 bash router.sh && break; sleep 3; done; bash bench/load_driver.sh new | grep -c ssid; }
for r in 1 2; do vendor; bash bench/both.sh ORIGINAL-c$r 4; own; bash bench/both.sh PR-c$r 4; done; echo END
