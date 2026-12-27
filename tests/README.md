# Tests

| folder | runs on | what |
|---|---|---|
| `firmware/` | Linux | the real `main.c` of the chip firmware against a simulation of the radio, the DMA rings and the link |
| `driver/` | Linux | the real TX and MTU functions of `rt2800eth.c` in user space; `faults.py` and `router.sh` for the router |
| `ethernet/` | Linux | `hosttest.py`: the MTU functions of the Ethernet driver; `build.sh`, `start.sh`, `ethtest.sh` for the router |
| `vlan/` | Linux | the script `05_radio_vlan` with the real busybox and uci, 83 configurations; `boottest.sh` for the function at boot |
| `first-round/` | router | older fault injection, made for an earlier state of the driver and of the Ethernet driver |

`SRC` is a checkout of the pull request, `OLD` an older `main.c` that shows the errors:

    bash firmware/all.sh SRC/package/firmware/rt3352-radio/src OUT OLD 500
    python3 driver/model.py DIR 100              # DIR has rt2800eth.c and rt2800eth.h from the patch 997-05
    python3 driver/model_mtu.py DIR
    python3 ethernet/hosttest.py SRC/target/linux/ramips/files/drivers/net/ethernet/ralink 256
    B=BUILT_TREE S=SRC bash vlan/host.sh

- `firmware/result.log` is the output for the state `a3896d2f0f` of the pull request. "old" is `8420d87b9a` and has to fail.
  Three of the 32 tests are marked with `limit:`: they show what the method cannot do and
  do not count wrong results there.
- `firmware/test-lose-status.patch` makes the firmware lose results on purpose, for a test on the chip.
- `driver/build.sh SOURCES OUT` builds the driver with switches for faults, `driver/router.sh` uses them. The `.log` files
  are from the RT-N65U.
