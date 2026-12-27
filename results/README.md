# Results

ASUS RT-N65U, client Intel AX1675x at the same place, one router. December 2026. Mbit/s.

## Throughput, vendor firmware against the free firmware

TCP, vendor / **free**, both firmwares in blocks in turns on the same device. "Forwarded" goes through the router with
NAT. One pass over all channels for each width, then more rounds in direct turns: 20 MHz on channel 1, 3, 4, 5, 6 and 11,
40 MHz on channel 5 to 13. All rounds count. The mean over all channels says most, single channels change a lot with the
other networks. The state was an earlier one of the pull request (26 December).

### 20 MHz

| Channel | Rounds | Download | Upload | forwarded down | forwarded up |
|---|---|---|---|---|---|
| 1 | 2/2 | 20.4 / **32.2** | 52.5 / **51.2** | 22.6 / **33.2** | 35.6 / **53.6** |
| 2 | 1/1 | 14.2 / **27.5** | 69.2 / **61.3** | 27.0 / **29.1** | 69.1 / **49.2** |
| 3 | 2/2 | 23.1 / **25.3** | 77.2 / **77.7** | 26.4 / **30.4** | 75.5 / **80.3** |
| 4 | 4/4 | 24.0 / **21.4** | 82.1 / **74.6** | 24.6 / **28.4** | 82.0 / **79.3** |
| 5 | 2/2 | 21.0 / **46.2** | 70.2 / **69.7** | 19.1 / **41.0** | 62.7 / **66.8** |
| 6 | 2/2 | 23.1 / **39.4** | 43.8 / **42.5** | 31.0 / **34.5** | 52.8 / **39.2** |
| 7 | 1/1 | 18.5 / **30.8** | 72.8 / **73.8** | 20.0 / **28.9** | 54.0 / **65.3** |
| 8 | 1/1 | 7.5 / **14.6** | 67.6 / **60.4** | 12.6 / **7.4** | 61.3 / **34.1** |
| 9 | 1/1 | 4.0 / **18.0** | 54.8 / **45.1** | 1.4 / **8.9** | 15.7 / **78.9** |
| 10 | 1/1 | 23.8 / **17.0** | 38.0 / **25.8** | 24.0 / **16.0** | 49.2 / **30.2** |
| 11 | 2/2 | 26.8 / **33.8** | 32.6 / **41.7** | 22.2 / **32.8** | 18.8 / **40.8** |
| 12 | 1/1 | 17.0 / **25.9** | 47.6 / **50.0** | 23.7 / **11.4** | 59.1 / **32.2** |
| 13 | 1/1 | 4.1 / **30.1** | 52.0 / **67.7** | 0.9 / **27.9** | 17.0 / **67.5** |
| all | | 17.5 / **27.8** | 58.5 / **57.0** | 19.7 / **25.4** | 50.2 / **55.2** |
| p (paired by channel) | | 0.004 | 0.500 | 0.084 | 0.541 |

Rounds in which the client could hardly send (median delay without load 20 ms or more): 0 of 21 / **0 of 21**.

### 40 MHz

| Channel | Rounds | Download | Upload | forwarded down | forwarded up |
|---|---|---|---|---|---|
| 1 | 1/1 | 39.9 / **61.9** | 38.9 / **60.2** | 34.7 / **55.6** | 25.1 / **57.5** |
| 2 | 1/1 | 65.5 / **67.2** | 35.8 / **79.5** | 63.4 / **71.9** | 26.1 / **74.6** |
| 3 | 1/1 | 72.5 / **76.9** | 99.9 / **118.2** | 72.0 / **74.3** | 78.8 / **103.5** |
| 4 | 1/1 | 65.8 / **60.3** | 76.2 / **109.5** | 70.9 / **51.0** | 72.2 / **100.6** |
| 5 | 2/2 | 13.8 / **49.1** | 23.8 / **76.0** | 13.3 / **44.2** | 20.3 / **69.0** |
| 6 | 2/2 | 27.2 / **29.8** | 27.1 / **37.4** | 6.3 / **30.5** | 11.6 / **39.3** |
| 7 | 2/2 | 13.5 / **55.0** | 1.9 / **84.5** | 4.2 / **54.5** | 1.8 / **80.9** |
| 8 | 2/2 | 13.9 / **43.0** | 36.5 / **78.5** | 12.2 / **42.1** | 31.3 / **78.5** |
| 9 | 3/3 | 11.4 / **0.4** | 30.1 / **0.9** | 4.9 / **13.1** | 15.3 / **19.6** |
| 10 | 3/3 | 9.0 / **6.8** | 10.6 / **1.4** | 11.9 / **1.8** | 14.4 / **1.0** |
| 11 | 2/2 | 32.2 / **12.0** | 45.1 / **23.4** | 22.2 / **19.1** | 24.1 / **30.5** |
| 12 | 3/3 | 23.6 / **9.1** | 35.2 / **13.1** | 15.5 / **5.7** | 33.6 / **16.1** |
| 13 | 3/3 | 11.2 / **8.2** | 16.3 / **21.4** | 2.0 / **4.5** | 8.9 / **20.9** |
| all | | 30.7 / **36.9** | 36.7 / **54.2** | 25.7 / **36.0** | 28.0 / **53.2** |
| p (paired by channel) | | 0.273 | 0.085 | 0.084 | 0.006 |

Rounds in which the client could hardly send: 10 of 26 / **12 of 26**.

What the numbers say:

- 20 MHz: the download is better (p = 0.004). No proven difference in the other directions.
- 40 MHz: higher on average in all directions. Only "forwarded up" is significant, without a correction for eight
  comparisons.
- 40 MHz with free air (channel 1 to 6, 8 and 11, 13 / **12** rounds): download 43 / **54**, upload 57 / **80**, forwarded
  40 / **55** and 43 / **78**.
- 40 MHz on channel 9, 10, 12 and 13: all rounds of the free firmware were disturbed, the vendor firmware had a few free
  ones. No comparison is possible there.

At times the client may not send for 90 ms and longer at 40 MHz. That happens with both firmwares. The chip then
reports the second half of the channel as busy for 80 to 90 % of the time.

## Encryption

One run each, download / upload:

| | 2.4 GHz, 20 MHz | 5 GHz, 40 MHz | MFP |
|---|---|---|---|
| WPA3-SAE | 38 / 61 | 100 / 74 | yes |
| mixed, WPA3 client | 38 / 53 | 97 / 79 | yes |
| mixed, WPA2 client | 37 / 57 | 108 / 78 | yes |
| WPA2 | 28 / 55 | 99 / 79 | no |

## CPU of the router

| change | effect |
|---|---|
| MTU 1518 to the chip: a radio frame in one packet instead of two | forwarded upload at 20 MHz 65-71 -> 79-97 |
| GRO waits 20 us for the next frame of an aggregate | merged packets 11 -> 17 KB on average, upload with four connections 90 -> 100-102 |
| no Ethernet header in `extra_tx_headroom` | mac80211 does not copy forwarded frames any more. Forwarded download 62 -> 78-80, free CPU 11 -> 19-22 % |

Without a benefit: RTS before each aggregate at 40 MHz, TXOP of 1 ms, fast-xmit, aggregates of 16 instead of 8 frames at
5 GHz, protection at 20 MHz, transmit power, retry limits.

## Full load

UDP in all four access categories, level of the beacons at an ESP32 next to the router (`load/`, `vendor/rate.sh`):

| load | vendor firmware | free firmware |
|---|---|---|
| 2 Mbit/s fixed | -13 to -41 dBm. One run lost the client after 3 s, one held for 16 s, then no beacon for at least 28 s | -16 to -43 dBm, silent after 11 s, with breaks |
| 6 Mbit/s OFDM fixed | -15 to -40 dBm, held for 14 s, then no beacon for at least 30 s | lost the client after about 3 s |
| automatic rate, 32 Mbit/s offered, 60 s | 3 runs without a disconnect, about 1,500 packets/s, -37 dBm (2 of the runs) | 3 runs, **one with 3 disconnects**, 3,900 packets/s at first, 850 to 1,900 at the end, -45 dBm |
| automatic rate, 12 Mbit/s offered, 60 s | not measured | 3 runs without a disconnect, 1,500 packets/s from start to end, -29 dBm |

With both firmwares the level drops by about 20 dB as soon as the radio sends without a break. 5, 11 or 20 dBm, the
calibration and the link tuner made no difference. The supply or the heat of the radio on this board could be the
reason. That was not measured, and there was only one router.

## Transmit results

A test firmware logged every frame, result and block ack in the chip (`load/trace.sh`, state `a3896d2f0f`). 11 runs,
1 to 20 dBm, 225,289 frames of A-MPDUs, 2,683 of them failed. No result was at a wrong frame. 7 frames were told as failed
although the client had them, because the block ack came later. 52 results had no matching block ack, all at the moment
of a disconnect; 25 of them could be checked and were right, for 27 there is nothing to compare with.
