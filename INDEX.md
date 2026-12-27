# Index

"runs on the router" means `bash router.sh < FILE`. FW is `vendor` or `own` (the free firmware).

## top level

| file | |
|---|---|
| `build.sh` | builds the programs and modules for the router into bin/, in WSL |
| `config.sh` | settings for all scripts; every script changes to this directory first |
| `connect5.ps1` | (re)connect to the open test network; waits up to 25 s |
| `owetest.ps1` | connect the PC to the test network |
| `router.sh` | run a command (stdin) on the router; a fresh OpenWrt without a password |
| `sae-test.ps1` | makes a random key only for the test networks N65U-T2 (2.4 GHz) and N65U-T5 (5 GHz). |
| `setup.sh` | CLIENT_MAC AP_MAC_PREFIX : puts your addresses in place of the placeholders |
| `sniff.py` | captures frames on the Ethernet adapter of the PC through Npcap |
| `soak.sh` | soak test: soak.sh MINUTES ; load in both directions and register reads, stops at a failure |
| `speed.py` | throughput over Wi-Fi: speed.py SOURCE-IP SECONDS [up\|down] |
| `wifiscan.ps1` | starts a Wi-Fi scan and lists the networks with this name |

## bench

| file | |
|---|---|
| `ab.sh` | IP PAIRS "A writes" "B writes" "check" : writes = list like R31=80 B66=38 M1334=0 VCO |
| `ab20.sh` | CHANNEL N FILE [BW] : N times both firmwares one after the other, 4 uploads of 5 s each, delay before and after |
| `ab_regs.py` | down\|up SEC STEP "NAME\|command" "NAME\|command" ... : switches between variants during ONE transfer |
| `abba.sh` | BW "CHANNELS" FILE [ORDER] : blocks own/vendor/vendor/own, per channel 1x down 5 s, 2x up 4 s, forwarded 4 s in each direction |
| `after_modes.sh` | CPU load after each special mode (channel 3, HT20) |
| `agg.sh` | runs on the router for T seconds: aggregates, rates and retries of the client |
| `aggregates.sh` | aggregate sizes for each setting during a download (runs on the router) |
| `air.py` | FILE : counts the frames that listen.py of the ESP32 has logged, per type and sender |
| `air.sh` | rd\|nd : what happens on the air: aggregate sizes, rates, radio buffer |
| `air2.py` | FILE... : RTS success, blocks, duration, frames per BA |
| `airtime.py` | FILE... : how the client spends its time |
| `back_forth.sh` | CHANNEL N FILE : HT40, fast change between both firmwares; delay, 1x down, 1x up, delay |
| `bbpv.py` | VENDOR... -- OWN... : baseband registers of all dumps side by side, only where the firmwares differ |
| `block.py` | FILE... : how often the client waits >=20 ms at 40 MHz, per firmware; exact Fisher test, also per group of channels |
| `block.sh` | ROUNDS : vendor and own firmware in turns, the order changes with each round; |
| `blocked.py` | FILE... : HT40 rounds with a blocked client (wait >=20 ms): down/up per firmware, permutation test |
| `both.sh` | NAME COUNT : 10 s download, 10 s upload, 5 s pause each time |
| `buffers.sh` | runs on the router: how full the radio memory is, once a second |
| `bundle.sh` | CHANNEL : 8 s download, the aggregate counters of the chip every second |
| `bundles.py` | FILE... : length of the client's aggregates (CTS->BA or BA->BA) and progress of the sequence number |
| `busy.sh` | how busy the channel is without own load |
| `capture.py` | FILE... : who sends what; distance and size of the acknowledged aggregates |
| `capture_down.sh` | CHANNEL MS FILE : ESP32 logs the frames AP<->client during a download (20 MHz wide: 40 MHz data stays invisible) |
| `capture_up.sh` | CHANNEL MS FILE : like capture_down.sh, but during on upload |
| `chan40.sh` | "CHANNELS" BW : delay of the client, throughput and CPU load of the running own firmware |
| `channel.sh` | CHANNEL HTMODE [noscan] : change 2.4 GHz (uci in RAM only), connect, measure twice |
| `compare.py` | compares the register dumps bench/reg/vendor.txt and bench/reg/own.txt |
| `compare.sh` | BW "BLOCKS" "ORDER" FILE : both firmwares per block of channels (comma), 4 directions of 6 s each |
| `compare2.sh` | own -> vendor -> own, 3x up/down each and a capture during the upload |
| `compare3.sh` | vendor / own in turns, 4x down/up each |
| `connect_n.sh` | CHANNEL BW N : connect N times and show the negotiated width |
| `connect_open.ps1` | (re)connect to the open test network; waits up to 25 s |
| `connect_owe.ps1` | connect to the test network with OWE |
| `connect_watch.ps1` | SEC : address and answer of the router every second after the connection |
| `counters.sh` | counters of driver, station and TCP on the router during an upload |
| `cpu.sh` | CPU shares and chip counters every second |
| `crypto.sh` | NETWORK N : throughput and free CPU over the existing connection |
| `curve.py` | IP SEC : long download, speed every 5 s |
| `curve2.py` | IP SEC WARMUP STEP : long download, throughput per step |
| `curve40.sh` | CHANNEL BW "ORDER" FILE SEC : long download after a pause of 30 s, mean of each 5 s |
| `delay.py` | SEC [load] : delay in each direction (UDP every 20 ms), with "load" a TCP download from half time on |
| `delay_compare.sh` | "FW:BW ..." CHANNEL : delay in each direction for both firmwares and widths |
| `direct.py` | FILE [SINCE] : pairs vendor/own (same channel, one right after the other); mean and sign test, exact or sampled |
| `direct.sh` | "CHANNELS" N FILE : N rounds; both firmwares right after each other on each channel (HT40), in alternating order; delay, 2x down, 2x up, delay |
| `dump_own.sh` | runs on the router: all registers with our firmware (kernel/inicmeas) |
| `dup.py` | TIME reg=val,reg=val ... : 6 s upload with each set of registers, prints share of duplicates and speed; then the old values again |
| `eval40.py` | FILE : means of both firmwares per channel from the lines of s40.sh |
| `ext.sh` | runs on the router: how busy the primary and the extension channel are, K is a label |
| `faulttest.sh` | on the router, with a driver built with tests/driver/faults.py: lost packets and allocations |
| `faulttest2.sh` | on the router, same driver: warm restarts and chip resets under load |
| `faulttest3.sh` | on the router, same driver: faults while the driver starts |
| `fill.sh` | runs on the router: fill level of the transmit queue in the chip (CTX-DTX), 250 samples, and the delay |
| `fill2.sh` | runs on the router: queues in the driver, the ring and the radio memory during a download |
| `flood.py` | SEC : UDP from the PC to a closed port of the router |
| `forward.py` | SEC down\|up : TCP Ethernet port <-> router (NAT) <-> Wi-Fi, both ends on this computer |
| `four.sh` | ["rd ru nd nu"] : record every second, started before the load |
| `four_variants.sh` | "CHANNELS" FILE N "VALUES" [BW] : own firmware, variants o=as in the driver, T=TXOP 1 ms, R=RTS, TR=both, in fast turns; download, upload, delay |
| `free_air.py` | FROM TO FILE... : only rounds with free air (client waits <20 ms before, and after if measured); permutation within the channels |
| `free_air.sh` | "CHANNELS" : how busy each channel is without own load (20 MHz) |
| `full_regs.sh` | FILE : all RF/BBP/MAC values |
| `full_regs2.sh` | runs on the router: counters of the firmware during a load (kernel/fwstat) |
| `full_regs3.sh` | runs on the router: the same with more counters |
| `fw.sh` | building blocks: vendor BW \| own \| chan FW CHANNEL BW \| measure NAME CHANNEL BW [SEC] |
| `gaps.py` | PCAP : when frames get lost and what happens around it |
| `gaps.sh` | runs on the router: what the chip does in short and long gaps, 3 s each |
| `gro.sh` | up\|down [N] : forwarded TCP stream; throughput, free CPU, bytes per forwarded packet (GRO) |
| `h40.sh` | CHANNEL BW : change the own firmware, connect the client, measure each direction with rates |
| `hears.sh` | down\|up : what does the router hear during a transfer? free/busy per half, checksum and PLCP errors, false CCA |
| `hold.sh` | keeps the laptop in the test network while the radio goes down and up, until bench/hold.stop exists |
| `hot.sh` | WARMUP STEP PAIRS "A" "B" : long download, the router switches between A and B |
| `hot3.sh` | WARMUP STEP ROUNDS "NAME\|command" ... : long download, the router switches through the variants |
| `ies.ps1` | SSID : print the elements (IEs) of beacon/probe response of the test network |
| `interval.sh` | SEC... : throughput with different intervals of the VCO calibration |
| `irq.sh` | runs on the router: Ethernet interrupts per second |
| `level.sh` | CHANNEL "dBm dBm ..." SEC : throughput and level at the ESP32 for each power setting |
| `listen.py` | evaluates bench/listen.txt of listen.sh, per second |
| `listen.sh` | CHANNEL "command" : ESP32 listens for 40 s, the router writes counters, with load |
| `load.sh` | down\|up N [SEC] : throughput (counted by the router), free CPU and packets/s, all measured on the router |
| `load_cpu.sh` | 20 s upload and the CPU load of the router (without a capture) |
| `load_driver.sh` | DIR\|new\|old : DIR has the modules (and rt3352-radio-1.bin), new = builds/new, replace the driver in RAM (old = the one in the flash) |
| `load_stage.sh` | STAGE CHANNEL [BW]: load a build and prepare everything for the measurements |
| `long_run.py` | IP SEC NAME : long download, counted every second, reconnects if it breaks; one line per minute |
| `loss.sh` | COUNT : 10 s upload, counters on the way chip -> CPU before/after |
| `many.py` | SEC N... : upload with N connections at once, in turns |
| `many_rounds.sh` | 4 rounds per width, in turns, with forwarding |
| `match.py` | puts the log of the ESP32 and a capture of the link to the chip on one time axis |
| `mon-mesh.sh` | monitor, ad-hoc and mesh interface once each, then the normal network again |
| `more.py` | N SEC up\|down [TARGET] : N TCP connections at once to the router (5002 up, 5001 down) |
| `mtu.sh` | "ORDER" [CHANNEL BW] : load the driver with max_length 0 or 2, then CPU and throughput |
| `nat.sh` | runs on the router: port forwarding between Ethernet and the test network for forward.py |
| `one_by_one.sh` | NAME STEP "mark\|values" ... : beacon level for each setting at rest, back to the base value after each |
| `overview.py` | 40MHZ_FILE 20MHZ_FILE COMPARE_FILE : channel by channel: all cells with a delay < 20 ms, 40 MHz and 20 MHz, download of both firmwares |
| `owe40.sh` | "ORDER" : open and OWE at 40 MHz on channel 3 in turns, throughput + free CPU, and a profile |
| `owe41.sh` | "ORDER" CHANNEL BW : open/owe in turns, download, upload, CPU, interrupts/s |
| `owe7.sh` | open\|owe : switch the test network, connect, measure twice, radio counters |
| `owetest.sh` | RADIO NOHWCRYPT : OWE network on radio0 (5 GHz) or radio1 (2.4 GHz) |
| `own_on.sh` | back to our firmware; $OPEN=1: test network open instead of OWE (not saved) |
| `p20.py` | FILE : difference own-vendor per round and channel, sign test (permutation) |
| `p3.sh` | "ORDER" : compare variants at 5 GHz (open), throughput + CPU |
| `p3b.sh` | "ORDER" FILE : 5 downloads and 2 uploads per variant at 5 GHz, after 25 s at rest |
| `pa_variants.sh` | CHANNEL SEC "name\|adr=value,adr=value" ... : level at the ESP32 and throughput for each set of registers |
| `pairs.py` | FILE... : RTS off/on in pairs (neighbouring measurements), mean, minimum and exact sign test |
| `pairs.sh` | "CHANNELS" BW "ORDER" FILE : both firmwares in turns, per block 4x download, 2x upload, 2x forwarded (down) |
| `per_channel.py` | BW FILE... : all rounds of both firmwares per channel; mean, 95 % range of the difference (bootstrap), permutation test, Holm |
| `per_second.py` | SEC up\|down : throughput every second |
| `per_second5.py` | per_second.py SEC up\|down : throughput every second |
| `ping_load.sh` | runs on the router: delay to the client without and with load |
| `pm.py` | PCAP : power save bit of the client in a capture of the link to the chip |
| `prof3.sh` | down\|up : profile during a transfer (router -> client) |
| `prof4.sh` | nu\|nd\|d4\|u4\|up\|down : profile in groups, forwarded or to the router |
| `prof5.sh` | nu\|nd\|up\|down : like prof4, with exact modules |
| `pv.sh` | "STAGES" CHANNEL [BW]: throughput, radio buffer and CPU per build |
| `queue_time.sh` | runs on the router: time shares of the queue in the chip and gaps between tx reports, 3 s each |
| `r66.sh` | "CHANNELS" FILE N "VALUES" [BW] : own firmware, BBP R66 (hex) in fast turns; download, upload, delay |
| `rate_change.sh` | SEC SIZE KBIT: overflows at a high rate, then slow frames behind them: the fixed rate changes every second |
| `raw.py` | PORT : one log of the ESP32 listener client firmware, unchanged |
| `raw2.py` | FILE : gaps between the RTS of the client and what happens in them |
| `reconnect.sh` | N : connect again without a change of the radio and measure shortly |
| `reconnect_curve.sh` | CHANNEL BW N [SEC] : connect again and show the curve |
| `regcompare.py` | VENDOR OWN : registers of both firmwares side by side |
| `reload.sh` | FROM TO : load the driver again, connect, 6 s up / 10 s down, save aggregates and registers |
| `restarts.sh` | NAME COUNT : restart only the radio chip, then 15 s of load; result of each start in bench/restarts.txt |
| `rssi.ps1` | signal at the client, once a second |
| `rts40.sh` | "CHANNELS" FILE N : own firmware, HT40, RTS before aggregates on/off in fast turns (download, upload, delay) |
| `run_stages.sh` | "STAGES" "CHANNELS" [BW] ["rd ru nd nu"] [ROUNDS] : throughput and idle CPU per direction. STAGE - = keep what is loaded |
| `rxerr.sh` | runs on the router: receive errors and duplicates for 7 s |
| `rxlog.py` | FILE : evaluates a receive log of a test firmware, duplicates and signal |
| `rxwi.py` | PCAP [STEP] : signal, SNR and frequency offset of received frames |
| `s40.sh` | BW "BLOCKS" "ORDER" FILE : both firmwares in blocks; per channel delay, 2x down, 2x up, forwarded down/up |
| `sae1.sh` | MODE BAND(2\|5) PROFILE : exactly one test network is on, connect, measure, log |
| `saetest.sh` | WPA3-SAE, mixed mode and WPA2 on both bands with the client |
| `seconds.sh` | "CHANNELS" : how busy both halves of the channel are (CCA counters of the chip) and the delay of the client |
| `seconds2.sh` | "CHANNEL:BW ..." : CCA (first/second half) once without and once with a connected client |
| `seconds3.sh` | N up\|down : Mbit/s at eth0 and CPU shares every second, with N connections |
| `series.py` | FILE : table from the VALUE lines of series.sh |
| `series.sh` | BW "CHANNELS" "ORDER(vendor\|own ...)" START : all channels per firmware, 5 s up and 5 s down on each |
| `series2.sh` | OUTPUT condition... : 15 s at rest and 42 s of load per condition; counted from second 14 on |
| `sets.sh` | sets of registers for other scripts: transmit power and gain, normal and reduced |
| `single.py` | evaluates single.sh: level of single packets |
| `single.sh` | CHANNEL MS LOADSEC [dBm] : single packets with time and level |
| `slow.sh` | IDX CATS SIZE KBIT SEC: runs on the router; fixed rate, one line per second |
| `smps.py` | PCAP : spatial multiplexing power save that the client announces |
| `sta.sh` | CHANNEL BW : router as a client of the open hotspot of on ESP32-S3; throughput in both directions |
| `stalls.py` | FILE... : pauses without on RTS of the client after a BA, longer than 12 ms |
| `state.sh` | runs on the router: 6 s of UDP, frames/s, aggregates, busy time, back-pressure, then registers |
| `storm.py` | storms of retries in the logs of two ESP32 |
| `switch_regs.sh` | DIRECTION(up\|curve) SEC_PER_PHASE PAIRS "SET_A" "SET_B" : changes registers during the load |
| `switch_to.sh` | vendor\|own : change the firmware and connect the client |
| `tab.py` | FILE... : means of both firmwares per channel (download, upload, forwarded) as Markdown |
| `tcp.sh` | NAME COUNT : 10 s upload; TCP retransmissions on the client, order/duplicates on the router |
| `tcpcap.py` | NAME : pauses over 40 ms and what happened before and after |
| `tcpcap.sh` | NAME : capture 8 s of upload on the router (headers only) |
| `tcpudp.sh` | runs on the router: TX per second with TCP alone and with on additional UDP stream |
| `tcpw_r.sh` | runs on the router: state of TCP (port 5001) and queue of the station each round |
| `testnet.sh` | runs on the router: open test network 192.168.77.0/24, only for one client, not committed |
| `threads.sh` | down\|up : which threads need CPU during a transfer, and packets/s |
| `twins.sh` | SEC "pattern of variants" : count for 1 s after each calibration (x = none) |
| `txop.sh` | "CHANNELS" FILE N "VALUES" [BW] : own firmware, TXOP of BE (in 32 us) in fast turns; download, upload, delay |
| `txst.py` | PCAP STEP : results of transmitted frames per step |
| `udp.py` | SEC : UDP as fast as possible to a closed port |
| `udp.sh` | NAME COUNT : UDP upload, counted at the interface of the router; then a TCP upload |
| `udpd.sh` | runs on the router: UDP download with rates, retries and aggregates |
| `up.py` | SEC NAME : upload, Mbit/s every second |
| `upload_ab.sh` | ROUNDS SEC BUILD... : builds in turns, 2 uploads each |
| `upload_only.sh` | upload only, order own vendor vendor own own vendor, 5x 10 s each |
| `v24.sh` | "VARIANTS" CHANNEL BW FILE [N] : compare variants at 2.4 GHz (throughput + CPU) |
| `v40.py` | compares two register dumps at 40 MHz |
| `var.sh` | "DIRS ..." CHANNEL [BW] : load each variant, measure 8 s down and 8 s up |
| `var2.sh` | "DIRS ..." CHANNEL [BW] : TCP from the router (down/up), forwarded (down/up) and idle CPU for each build |
| `varm.py` | FILE... : CPU time per Mbit/s for each variant from the output of v24.sh, p3.sh |
| `wait.sh` | CHANNEL BW "ORDER" FILE : only delay without load and upload, many changes |
| `watch.sh` | SEC : download/upload in turns and radio counters every second |
| `watch_r.sh` | runs on the router: one line per second for watch.sh |
| `width.sh` | FW "CHANNELS" N FILE : how often does the client negotiate 40 MHz? (rates over 144.4 = 40 MHz); then throughput |
| `yield_len.py` | FILE... : yield of air time of the client's aggregates by length; progress from BA to BA |
| `yield_lib.py` | reads the logs of the ESP32 for airtime.py, stalls.py, yield_len.py |

## bench/prof

| file | |
|---|---|
| `alignment.py` | where alignment faults come from (samples of kernel/epcprof) |
| `eval.sh` | flat\|groups\|modules\|alignment : evaluates bench/prof/prof.txt with the symbols of the built tree |
| `flat.py` | samples per function and per module |
| `groups.py` | samples per task (driver, mac80211, TCP, ...) |
| `modules.py` | samples per function with the callers included |

## load

| file | |
|---|---|
| `abba.sh` | A B ROUNDS : throughput TCP down/up and UDP with two firmwares in turn |
| `bctest.sh` | NAME IFACE SEC SIZE KBIT: broadcast load, ESP32 listens (AP beacons, AP data, AP acks, laptop, others; count@dBm) |
| `build_driver.sh` | PATCH.py NAME: test driver from the built tree plus a patch into load/NAME.ko |
| `build_fw.sh` | NAME [patch.py ...]: builds a test firmware from the tree into load/NAME.bin |
| `cal_switches.py` | patches rt2800eth.c: module parameters that turn VCO and gain calibration and the link tuner off |
| `calrun.sh` | NAME VCO GAIN TUNE IDX SEC SIZE KBIT : load with the calibrations switched on or off |
| `check1.py` | compares what the firmware told for each frame with the block acks from the air |
| `check2.py` | told result against the block acks that were there when it was told (they are logged up to 100 us later) |
| `check3.py` | told result against the block acks that were there when it was told (they are logged up to 100 us later) |
| `count.sh` | NAME SEC SIZE KBIT PROG [IDX]: load from the router, laptop counts packets (packets@level/receive rate per second); IDX only with our driver |
| `deaf.sh` | NAME ACTION WAIT |
| `deaf_r.sh` | ACTION WAIT: slow load until the radio is deaf, then stop the load, ACTION, and see when it hears again |
| `declog.py` | reads the log of a firmware built with fwlog.py: frames, results, block acks |
| `double_blocks.py` | a block of 128 bytes that is there twice in a row: fetch error of fwstat (same request number twice) |
| `esp.py` | CHAN SEC AP CLIENT: listener on ESP_PORT |
| `fault_fw.py` | test firmware: hardware counters, results that are read too late or thrown away |
| `fault_run.sh` | BIN SEC SIZE KBIT IDX ROUNDS : counters with a test firmware |
| `fetch_log.sh` | OUT: fetch the log of balog.bin |
| `fwlog.py` | test only: log of frames, results, block acks and reports in the RAM of the chip |
| `lapt.ps1` | -sec N : packets and level at the client, once a second |
| `lapt2.ps1` | the same with receive rate and state of the connection |
| `load_fw.sh` | BIN\|alt: another firmware for the chip, with the installed modules; the flash stays as it is |
| `load_module.sh` | KO [PARAMS]: load another rt2800eth.ko with the firmware in /tmp/r3 |
| `load_r.sh` | SEC SIZE KBIT [TXPOWER_mBm] : UDP in four categories, then the counters |
| `load_r_v.sh` | SEC SIZE KBIT [TXPOWER_mBm] : UDP in four categories, then the counters |
| `long.sh` | NAME IDX SEC SIZE KBIT POWER_mBm PROG : load with a fixed rate, seen by router and laptop at the same time |
| `long_r.sh` | on the router: long_r.sh IDX SEC SIZE KBIT POWER PROG ; one line per second: beacons sent, results, station |
| `long_short.sh` | NAME IDX SEC SIZE KBIT POWER PROG : long.sh as one line per 3 s, router and laptop |
| `misfit.py` | LOG... : results that fit no open frame, with what happened around them |
| `monitor.sh` | NAME IDX SEC SIZE KBIT [PROG]: slow load, and what the radio itself silent receives |
| `monitor_short.sh` | NAME ... : monitor.sh, short output |
| `no_blockack.py` | the frames told ok without a block ack, grouped, with the events around the first of each group |
| `normal.sh` | NAME IFACE: 60 s of ordinary downlink load (UDP, 32 Mbit/s offered, automatic rate); disconnects seen by the laptop |
| `notifier_fail.py` | patches rt2800eth.c: the registration of the netdevice notifier fails on purpose |
| `restart.sh` | reboot, test network (uncommitted), tools |
| `rule.py` | plays the rule "a success belongs to the first frame that a block ack has confirmed, a failure to the first one |
| `show.py` | LOG RING TID FROM TO |
| `sim_random.sh` | OLD_REV [SEEDS]: random tests of the simulation for the firmware in the tree and in an older revision |
| `trace.sh` | NAME BIN SEC SIZE KBIT IDX POWER : restarts the chip (empty log), one load, fetches the log, compares |
| `ts.py` | NAME : puts the time in front of each line |
| `two_ears.sh` | NAME SEC SIZE KBIT PROG [IDX]: load; laptop (packets@level/receive rate) and ESP32 (AP beacons/data) side by side |

## radio

| file | |
|---|---|
| `ab.sh` | IP PAIRS "A writes" "B writes" "check" : writes = list like R31=80 B66=38 M1334=0 VCO |
| `bbp.sh` | runs on the router: all BBP and RF registers |
| `blind.sh` | IP RUNS : downloads of 5 s; in a bad phase (failed>40) calibrate the VCO or do nothing, in turns |
| `dump.sh` | all MAC registers except the counters that are cleared when read |
| `espcmd.py` | PORT TIMEOUT COMMAND... : sends commands to the test firmware, reads until DONE |
| `esprun.py` | like espcmd.py, but reads the commands from stdin (one session, no restart of the ESP32) |
| `eval.py` | evaluates tssi.sh: transmit level at the router and at the ESP32 over time |
| `five.sh` | signal of several networks at the laptop while the router sends |
| `lib.sh` | functions for the router: read and write MAC, BBP and RF registers through /proc/inicmeas |
| `listen.py` | PORT COUNT : listens for 57 s several times, prints "time beacon data client" (dBm) every second |
| `loadfw.sh` | loads the firmware in $1 (empty = image) into the chip |
| `q.sh` | runs on the router: load of the chip, air time and link for 7 s |
| `rssi.sh` | signal at the laptop at rest and under load |
| `series.sh` | several sets of registers against the normal ones, with ab.sh |
| `sig.sh` | runs on the router: signal, gain and rate of the client for 32 s |
| `sn.py` | FILE : frames per second from a log of the ESP32 |
| `sweep.sh` | IP REG VALUE... : download with different register values |
| `time.sh` | does throughput depend on the time since the start or on a new connection |
| `trans.sh` | runs on the router: limits of the link to the chip with radio off |
| `tssi.sh` | transmit level at the router and at the ESP32 with normal and reduced power |
| `txp.sh` | IP DBM... : download of the client at different power levels (not saved) |
| `txr.sh` | IP VALUE... : download of the client, TX_PWR_CFG_0..2 set to VALUE (hex) or vendor |
| `udp.py` | IP KBIT MS : UDP stream from the router, loss and gaps |
| `vgc.sh` | REG VALUE... : download/upload of the ESP32 with different BBP values |
| `warm.sh` | download of the client before and after load to another station |

## vendor

| file | |
|---|---|
| `dump.sh` | runs on the router: registers of the vendor firmware through its private requests |
| `inicd.c` | loader and watchdog for the vendor firmware |
| `inicreg.c` | inicreg IF TARGET-MAC IOCTL(hex) ARG... : private requests to the vendor firmware, prints the answers |
| `on.sh` | load the vendor firmware into the chip (RAM only), test network on eth0.3; back to the image: bench/own_on.sh |
| `on40.sh` | load the vendor firmware into the chip (RAM only), test network on eth0.3; back to the image: bench/own_on.sh |
| `profile.sh` | Writes the RT3352 profile to stdout; settings come in as INIC_* variables. |
| `rate.sh` | MODE MCS: vendor firmware with a fixed rate (CCK 1 = 2 Mbit/s, OFDM 0 = 6 Mbit/s, HT 33 = automatic) |
| `start.sh` | vendor firmware in the chip (RAM only), the sequence that works; copies the helpers first |
| `vlan.sh` | LAN on VLAN 5, chip alone in VLAN 1. Not saved; without /tmp/vlan-ok the router reboots after 100 s |
| `vlan_undo.sh` | runs on the router: ports and VLANs back to the normal state, after vlan.sh |

## router

| file | |
|---|---|
| `bcast.c` | bcast IFACE SEC SIZE KBIT: raw broadcast frames (EtherType 0x88b6, local experiments) |
| `ethsniff.c` | ethsniff IFACE SEC: frames by direction, source, destination, type and VLAN tag (kernel and in the frame) |
| `inicctl.c` | Talks to the radio firmware: inicctl IFACE hello \| r ADDR [N] \| w ADDR VAL \| bench N \| dump ADDR LEN FILE |
| `rxlisten.c` | rxlisten IFACE SEC LAPTOPMAC: per second, frames received by this radio: laptop, acks, neighbours (count, mean and strongest level) |
| `tcpi.c` | port 5005: sends like tput and prints once a second what the kernel knows about the connection |
| `tput.c` | test server: port 5001 sends, 5002 receives, UDP 5003 echoes |
| `udpb.c` | udpb IP SECONDS [SIZE] : sends UDP as fast as the socket takes it |
| `udpq.c` | udpq IP SECONDS SIZE KBIT : UDP in all four access categories, KBIT each |
| `udpt.c` | UDP port 5006: returns each datagram with the time it was here |

## kernel

| file | |
|---|---|
| `build-rt2x00.sh` | SOURCES OUT [PATCH.py...] : builds the rt2x00 modules from other sources (Linux or WSL) |
| `build.sh` | [MODULE...] : builds the test modules (Linux or WSL); OPENWRT is a built tree for ramips/rt3883 |
| `epcprof/epcprof.c` | sampling profiler with a guessed call chain (every text address on the stack) |
| `fwstat/fwstat.c` | reads the counters of the radio firmware, cat /proc/fwstat |
| `inicmeas/inicmeas.c` | listens to and loads the link between host and radio chip |
| `n65mtu/n65mtu.c` | raises the MTU limit of eth0 like the Ethernet patch does |
| `rxtest/rxtest.c` | hand hand-made radio packets to the stack as if eth0 got them |
| `txlen/txlen.c` | sends 200 frames of one length to the radio chip; they are counted there as bad |
| `txtest/txtest.c` | send a forged register request to the radio chip |
| `vlanoff/vlanoff.c` | turn VLAN TX offload of eth0 off (on=0) or on (on=1) |
