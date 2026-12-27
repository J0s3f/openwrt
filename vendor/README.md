# Measurements with the vendor firmware

To compare, the chip can run the original firmware. It is loaded into its RAM through Ethernet, nothing is written to a
flash. After a reboot of the router the free firmware is back.

## The firmware is not here

It is proprietary, Ralink "iNIC" firmware 2.5.0.4, and this repository does not have it. The file that was used is in the
sources of an alternative firmware for these routers:

<https://github.com/moonman/rt-n56u/blob/dc8a20912e7306d882aa848901e4a9511cd02e06/trunk/vendors/Ralink/RT3883/iNIC_ap.bin>

| | |
|---|---|
| size | 423560 bytes |
| SHA-256 | `d7c5739ceba9f6840a37a4da4abe8cdda6de27eb65eb6f7e0e6d5901a2a89b25` |

Save it as `vendor/rt3352-inic.bin` and check it with `cd vendor && sha256sum -c SHA256SUMS`. Git ignores the file. Whether
you may use it is for you to find out.

## Files

| file | content |
|---|---|
| `inicd.c` | loader and watchdog, own code: answers the boot ROM of the chip, sends settings and firmware, watches the heartbeat |
| `profile.sh` | writes the settings of the vendor firmware |
| `on.sh`, `on40.sh` | stop our driver, start the vendor firmware with 20 or 40 MHz |
| `vlan.sh`, `vlan_undo.sh` | LAN into VLAN 5, the chip alone into VLAN 1 where its firmware expects it, and back. **Without `vlan.sh` the client connects but no data passes** |
| `start.sh` | all steps in the right order for the current driver, and a check by BSSID |
| `rate.sh` | fixed rate: `CCK 1` = 2 Mbit/s, `OFDM 0` = 6 Mbit/s, `HT 33` = automatic |
| `dump.sh`, `inicreg.c` | read registers through the private requests of the vendor firmware |
| `test/` | loader against a simulated chip: lost and corrupt blocks, lost heartbeat, forged packets |

## Use

    bash build.sh                        # builds inicd and inicreg too
    bash router.sh < bench/testnet.sh
    bash vendor/start.sh                 # must end with "vendor firmware confirmed by BSSID"
    python speed.py 192.168.77.109 10 down
    bash vendor/rate.sh CCK 1            # fixed 2 Mbit/s
    bash load/restart.sh                 # reboot, back to the free firmware

`bench/fw.sh` has functions for comparisons in turns: `vendor`, `own`, `chan`, `measure` and `is_fw`. `is_fw` looks at the
BSSID, because it is easy to measure the wrong firmware: the vendor firmware uses ...b0, the test network of the driver
...b1. `bench/s40.sh`, `abba.sh`, `pairs.sh` and `direct.sh` use them. `vlan.sh` starts a timer that reboots the router after
100 s if `/tmp/vlan-ok` does not appear, so that a mistake does not lock you out.

The loader without a router, on Linux:

    cd vendor/test && gcc -O2 -DNOTIFY_MS=1500 -DMAC_MS=3000 -DHEARTBEAT_MS=1500 -DBACKOFF_MS=2000 -o inicd ../inicd.c
    unshare -rn bash one.sh . lossy 20
