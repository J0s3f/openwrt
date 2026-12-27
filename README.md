# Test and benchmark tools for the RT3352 (2.4 GHz) of the ASUS RT-N65U

The RT-N65U has its 2.4 GHz radio on a second chip, a Ralink RT3352, that is connected by Ethernet. The pull request
<https://github.com/openwrt/openwrt/pull/27957> adds a free firmware for that chip and a driver. This branch has the
tools that were used to develop, measure and compare it. They are **not part of the pull request** and nothing here is
needed to use the router. The branch shares no history with OpenWrt, it only has these files.

Everything was written with the help of AI. Licence: GPL-2.0-or-later.

## What is here

| folder | content |
|---|---|
| `tests/` | tests of the code without a router: simulation of the chip for the firmware, model of the driver, Ethernet driver, VLAN script. And fault injection on the router |
| `bench/` | throughput, delay, CPU load, comparison of two firmwares, encryption, captures, evaluation |
| `load/` | behaviour under full load, trace of every frame in the chip, disconnects |
| `radio/` | registers, transmit power and calibration, with an ESP32 as second client |
| `vendor/` | the same measurements with the **vendor firmware**: loader, setup, and [where to get the firmware](vendor/README.md) |
| `router/` | small programs for the router: TCP and UDP sources and sinks, register access |
| `kernel/` | test modules: counters of the firmware, link to the chip, profiler, forged packets |
| `esp32/` | firmware for an ESP32: Wi-Fi client, and passive listener that measures the level |
| `results/` | [what was measured](results/README.md) |

[INDEX.md](INDEX.md) lists every script with one line.

## Setup that the scripts expect

- A Windows PC with Git Bash, Python 3 and WSL. In WSL a built OpenWrt tree with the pull request, for `ramips/rt3883`.
- Its Ethernet port at the LAN of the router with the address `192.168.1.11`, the router is `192.168.1.1`.
- Its Wi-Fi adapter with the name `WiFi`. It is the client of the test network.
- A router **without a root password**, as after a fresh installation. So use it only on a bench, not in a real network.
- For `radio/` and parts of `load/` and `bench/`: an ESP32 or ESP32-S3. It is at a USB port of the PC (`ESP_PORT`), or at a
  small Linux computer that `ssh pi@esp-host` reaches. `esp-host` is a placeholder, so is `PC_ADDRESS` in `bench/sta.sh`.
  That computer needs `radio/espcmd.py`, `radio/esprun.py` and `radio/listen.py` in `/tmp` or `/tmp/n65u`.

Some scripts read the output of `netsh`. They know the German and the English words.

    export OPENWRT=/home/user/openwrt                    # path inside WSL
    ssh-keyscan 192.168.1.1 > known_hosts                # compare the key with the router first
    bash setup.sh CLIENT_MAC AP_MAC_PREFIX               # your addresses in place of the placeholders
    bash build.sh                                        # programs and modules for the router into bin/
    bash router.sh < bench/testnet.sh                    # open test network, only for this client, not saved
    bash -c '. bench/fw.sh; helpers; con; echo "client has $I"'

In Windows a profile `N65U-OPEN-Test` for the open network has to exist. `config.sh` has the other settings. All
changes on the router are in RAM only, a reboot brings the saved state back. `bench/testnet.sh` uses `uci` without a
commit, so do not save anything in LuCI meanwhile.

## Examples

    python speed.py 192.168.77.109 10 down               # TCP from the router to the client, 10 s
    python bench/forward.py 10 up                        # Wi-Fi to Ethernet through the router with NAT
    python bench/delay.py 10 load                        # delay in each direction, half of it under load
    bash bench/load.sh down 3                            # throughput, free CPU and packets/s, counted by the router
    bash bench/four_variants.sh "4 11" out.txt 5 "o R"   # settings in fast turns, against changes of the channel
    bash bench/s40.sh 40 "1,2,3 4,5,6" "vendor own own vendor" out.txt   # both firmwares in turns
    python bench/tab.py out.txt                          # the table of it
    bash bench/prof5.sh nd                               # where the CPU time goes with forwarded download
    bash load/build_fw.sh balog fwlog.py                 # firmware that logs every frame in the RAM of the chip
    bash load/trace.sh run1 balog 10 1400 9000 4294967295 2000           # load, fetch the log, check the results

## State of the scripts

These are the tools as they were used, made quickly and for one setup. For this branch they got English names, texts and
one common configuration, and the addresses of the devices were replaced. Checked after that:

- all scripts: syntax, and that the files they use exist
- all programs in `router/` and `vendor/` and all modules in `kernel/` build, and so does the driver with the switches
  for fault injection
- `tests/firmware`, `tests/driver`, `tests/vlan`, `tests/ethernet/hosttest.py` and the loader with the simulated chip run
  with the results that they had before
- the scripts that evaluate comparisons (`tab`, `direct`, `blocked`, `p20`, `pairs`, `per_channel`, `free_air`, `block`)
  give the same numbers for the old measurements

The scripts that need the router were **not run again** after the change. Some belong to old states of the driver or of
the firmware: `counters.sh`, `faulttest*.sh`, `fill*.sh` or `state.sh` need parameters or counters that only test builds
had. Not here: raw logs and captures, register dumps, the analysis of the vendor firmware, and scripts that only moved
patches around.
