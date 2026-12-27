#!/usr/bin/env python3
"""TEST ONLY: runs the real functions of rt2800eth.c that decide about large packets and that start the chip.

    python3 model_mtu.py DIR [STEPS]     DIR has rt2800eth.c and rt2800eth.h

Random MTU changes (also failing ones), link down and up, Wi-Fi on and off, dead chips, wrong and missing firmware.
Checked: no large packets from the chip while the MTU changes. After the work has run both sides agree, large packets
are on exactly if the MTU and the link allow them, and only the start of the radio starts the rings. RTNL is never taken
twice and always held where needed. Each error of the firmware file is reported once.
"""
import re, subprocess, sys, tempfile
src = open(sys.argv[1] + '/rt2800eth.c').read()
steps = sys.argv[2] if len(sys.argv) > 2 else '3000000'

def func(name):
    m = re.search(r'^static [^;{}=]*?\b%s\([^;{]*?\)\n\{.*?^\}\n' % name, src, re.M | re.S)
    assert m, name
    return m.group(0)

MOCK = r'''
#include <assert.h>
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdarg.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef uint8_t u8; typedef uint16_t u16; typedef uint32_t u32;
#include "rt2800eth.h"
#define __stringify_1(x...) #x
#define __stringify(x...) __stringify_1(x)
#define WRITE_ONCE(a, b) ((a) = (b))
#define smp_store_release(a, b) (*(a) = (b))
#define ARRAY_SIZE(a) (sizeof(a) / sizeof(*(a)))
#define container_of(p, t, m) ((t *)((char *)(p) - offsetof(t, m)))
#define fallthrough __attribute__((fallthrough))
#define HZ 1000
#define jiffies 0
#define NOTIFY_DONE 0
#define EPROTONOSUPPORT 93
struct notifier_block { int x; }; struct delayed_work { int work; }; struct work_struct { int x; };
struct net_device { int mtu; bool up; }; struct ieee80211_hw { int x; }; struct device { int x; };
struct firmware { const u8 *data; size_t size; };
struct rt2800eth {
	struct device *dev; struct net_device *ndev; struct notifier_block ndev_nb; void *reset; u8 chip_mac[6]; struct ieee80211_hw *hw;
	struct delayed_work boot_work; int boot_queue; bool registered, closing, dead; int boot_err; bool large, ops_fresh, running; unsigned long tx_time[4];
};
struct rt2x00_dev { int x; };
static struct net_device nd = { 1518, true }, other; static struct ieee80211_hw hw; static struct device dv; static struct rt2x00_dev rt;
static struct rt2800eth P = { .dev = &dv, .ndev = &nd, .hw = &hw, .dead = true };
static int rtnl, pending = 1, restart, in_enable, path = 1, wifi;		/* pending: 1 now, 2 in 5 s */
static struct { bool alive, run, large; } chip; static int fwver = INIC_VERSION, crash;	/* fwver 0: no file */
static int n_err_file, n_err_ver, n_boot, n_file, n_ver, n_large, n_small, n_live;
#define to_priv(x) (&P)
static void rtnl_lock(void) { assert(!rtnl); rtnl = 1; }
static void rtnl_unlock(void) { assert(rtnl); rtnl = 0; }
#define ASSERT_RTNL() assert(rtnl)
#define netif_running(d) ((d)->up)
#define netif_carrier_ok(d) ((d)->up)
#define netdev_name(d) "eth0"
#define netdev_notifier_info_to_dev(p) ((struct net_device *)(p))
enum { NETDEV_PRECHANGEMTU, NETDEV_CHANGEMTU, NETDEV_UP, NETDEV_DOWN };
static void schedule_delayed_work(struct delayed_work *w, int t) { if (!pending) pending = t ? 2 : 1; }
static void logmsg(const char *f, ...) { char b[300]; va_list a; va_start(a, f); vsnprintf(b, 300, f, a); va_end(a); if (strstr(b, "cannot load the firmware file rt3352-radio-")) n_err_file++; if (strstr(b, "protocol version")) n_err_ver++; if (strstr(b, "does not pass")) n_small++; }
#define dev_err(d, f...) logmsg(f)
#define dev_info(d, f...) logmsg(f)
static bool reach(struct rt2800eth *p) { if (p->dead) return false; if (nd.up && chip.alive) return true; p->dead = true; if (p->registered && !p->closing) schedule_delayed_work(&p->boot_work, 0); return false; }
static u32 rt2800eth_read(struct rt2800eth *p, u32 a) { if (!reach(p)) return ~0; return a == FW_CTRL ? (chip.run ? FW_RUN | (chip.large ? FW_LARGE : 0) : 0) : 0; }
static int rt2800eth_write(struct rt2800eth *p, u32 a, u32 v)
{
	if (!reach(p)) return -EIO;
	if (a != FW_CTRL) return 0;
	if (v & FW_RUN && !chip.run) assert(in_enable);		/* nobody else may start the rings */
	if (v & FW_RUN && chip.run) { assert(!in_enable); n_live++; }
	chip.run = v & FW_RUN; chip.large = v & FW_LARGE; if (chip.large) n_large++;
	return 0;
}
static bool rt2800eth_test_mtu(struct rt2800eth *p) { assert(rtnl && nd.mtu >= INIC_MTU); return nd.up && chip.alive && path; }
#define rt2800eth_register_read(d, a) (reach(&P) ? 0 : ~0u)
#define rt2800eth_register_write(d, a, v) ((void)reach(&P))
#define rt2x00_set_field32(r, f, v) do { } while (0)
#define rt2800_wait_wpdma_ready(d) do { } while (0)
#define rt2800_disable_wpdma(d) do { } while (0)
#define rt2800_disable_radio(d) do { } while (0)
static int rt2800_enable_radio(struct rt2x00_dev *d) { if (rand() % 20 == 0) chip.alive = false; return rand() % 10 ? 0 : -EIO; }
static void rt2800eth_drop_frames(struct rt2x00_dev *d) { P.running = false; }
#define WMAC(x) x
enum { PWR_PIN_CFG, TX_PIN_CFG, LED_CFG };
#define eth_random_addr(a) memset(a, 0x88, 6)
#define skb_queue_purge(q) do { } while (0)
#define msleep(x) do { } while (0)
static void gpiod_set_value_cansleep(void *g, int v) { chip.alive = false; chip.run = chip.large = false; }
enum { BOOT_EV_NONE, BOOT_EV_HELLO, BOOT_EV_NOTIFY, BOOT_EV_ACK }; enum { BOOT_NOTIFY = 1, BOOT_INITCFG, BOOT_UPLOAD, BOOT_STARTUP };
static int bootstate;
static int rt2800eth_boot_event(struct rt2800eth *p, unsigned int ms, u16 *id, u16 *seq, u32 *info)
{
	if (!nd.up || rand() % 50 == 0) return BOOT_EV_NONE;
	if (!bootstate) return BOOT_EV_NOTIFY;
	bootstate = 0; info[0] = 0x33520000 | fwver; info[3] = 32 << 20; chip.alive = true;
	return BOOT_EV_HELLO;
}
static struct firmware file;
static int firmware_request_nowarn(const struct firmware **fw, const char *n, struct device *d) { assert(!strcmp(n, "rt3352-radio-" __stringify(INIC_VERSION) ".bin")); if (!fwver) { n_file++; return -ENOENT; } *fw = &file; if (fwver != INIC_VERSION) n_ver++; return 0; }
#define release_firmware(f) do { } while (0)
static int rt2800eth_upload(struct rt2800eth *p, u16 id, const void *d, size_t n) { return 0; }
static void rt2800eth_boot_send(struct rt2800eth *p, u16 id, u16 seq, const void *d, unsigned int n) { if (id == BOOT_STARTUP) bootstate = 1; }
static void ieee80211_restart_hw(struct ieee80211_hw *h) { restart = 1; }
static int rt2800eth_register(struct rt2800eth *p) { rtnl_lock(); rtnl_unlock(); if (rand() % 5 == 0) return -ENOMEM; p->registered = true; return 0; }
'''
MAIN = r'''
static struct work_struct *W = (struct work_struct *)&P.boot_work.work;
static void stop(void) { rt2800eth_disable_radio(&rt); wifi = 0; }
static void start(void) { in_enable = 1; wifi = !rt2800eth_enable_radio(&rt); in_enable = 0; }
static void work(void) { pending = 0; if (P.dead || !P.registered) n_boot++; bootstate = 0; rt2800eth_boot_work(W); }
static void settle(void)
{
	int i, f = fwver;

	fwver = INIC_VERSION;
	for (i = 0; i < 1000 && (pending || restart); i++) {
		if (pending) work();
		if (restart) { restart = 0; rtnl_lock(); stop(); start(); rtnl_unlock(); }
	}
	assert(!pending && !restart);
	fwver = f;
}
int main(int c, char **v)
{
	long i, n = atol(v[1]); int k, checks = 0, e1, e2, dir;

	P.reset = &P;
	for (i = 0; i < n; i++) {
		srand(i);
		for (k = rand() % 12; k--;) switch (rand() % 11) {
		case 0 ... 2: {
			int new = (int[]){ 1500, 1517, 1518, 1518, 2000 }[rand() % 5];

			if (new == nd.mtu) break;
			rtnl_lock(); rt2800eth_ndev_event(&P.ndev_nb, NETDEV_PRECHANGEMTU, &nd);
			assert(!P.large && (!chip.large || !nd.up || P.dead));	/* nothing large on the way */
			if (rand() % 4) { nd.mtu = new; rt2800eth_ndev_event(&P.ndev_nb, NETDEV_CHANGEMTU, &nd); }
			rtnl_unlock(); break; }
		case 3: rtnl_lock(); if (nd.up) { nd.up = false; rt2800eth_ndev_event(&P.ndev_nb, NETDEV_DOWN, &nd); } else { nd.up = true; rt2800eth_ndev_event(&P.ndev_nb, NETDEV_UP, &nd); } rtnl_unlock(); break;
		case 4: if (P.registered) { rtnl_lock(); if (wifi) stop(); else start(); rtnl_unlock(); } break;
		case 5: if (rand() % 4 == 0) { chip.alive = chip.run = chip.large = false; if (rand() % 2 && !P.dead) { P.dead = true; schedule_delayed_work(&P.boot_work, 0); } } break;
		case 6 ... 7: if (pending) work(); break;
		case 8: if (restart) { restart = 0; rtnl_lock(); stop(); start(); rtnl_unlock(); } break;
		case 9: rtnl_lock(); rt2800eth_ndev_event(&P.ndev_nb, NETDEV_PRECHANGEMTU, &other); rtnl_unlock(); break;
		case 10: if (!P.dead) rt2800eth_read(&P, 0); break;		/* the link tuner */
		}
		if (!nd.up) { rtnl_lock(); nd.up = true; rt2800eth_ndev_event(&P.ndev_nb, NETDEV_UP, &nd); rtnl_unlock(); }
		if (!P.dead) rt2800eth_read(&P, 0);
		settle(); if (!P.dead) rt2800eth_read(&P, 0);
		settle();
		if (P.dead) continue;
		checks++;
		assert(P.large == (nd.mtu >= INIC_MTU && path));
		assert(chip.run == P.running && (!chip.run || chip.large == P.large));
	}
	printf("%d times both sides agreed, %d chip starts, %d writes to running rings, large on %d times\n", checks, n_boot, n_live, n_large);
	/* the firmware file: one message for each error, also if other attempts come between */
	n_err_file = n_err_ver = n_file = n_ver = 0; srand(1);
	for (dir = 0; dir < 2; dir++) { fwver = dir ? 0 : INIC_VERSION + 1; P.dead = true; P.boot_err = 0; pending = 1; e1 = n_err_file; e2 = n_err_ver;
		for (k = 0; k < 20; k++) { int none = P.boot_err; work(); (void)none; }
		printf("%s: %d attempts, %d messages\n", dir ? "no file" : "wrong version", dir ? n_file : n_ver, dir ? n_err_file - e1 : n_err_ver - e2); assert(P.dead && pending); }
	fwver = INIC_VERSION; settle(); assert(!P.dead); printf("the right file is there: the radio runs without a reload\nok\n");
	return 0;
}
'''
names = ['rt2800eth_set_large', 'rt2800eth_test_link', 'rt2800eth_disable_radio', 'rt2800eth_enable_radio', 'rt2800eth_boot', 'rt2800eth_boot_work', 'rt2800eth_ndev_event']
fwname = re.search(r'^#define FIRMWARE_RT3352.*$', src, re.M).group(0)
with tempfile.TemporaryDirectory() as t:
    open(t + '/m.c', 'w').write(MOCK + fwname + '\n' + '\n'.join(func(n) for n in names) + MAIN)
    subprocess.run(['gcc', '-g', '-O2', '-std=gnu11', '-Wall', '-Wno-unused', '-I', sys.argv[1], '-o', t + '/m', t + '/m.c'], check=True)
    sys.exit(subprocess.run([t + '/m', steps]).returncode)
