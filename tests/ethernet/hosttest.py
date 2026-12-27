# Runs the MTU functions of the driver on the PC against simulated registers.
# usage: python3 hosttest.py DIR_WITH_mtk_eth_soc.c SHINFO_SIZE   (256 on the RT3883 kernel)
# Prints the jumbo register for each way to an MTU, and whether a frame that the engine may still
# hold is longer than the RX buffers at the moment when RX DMA starts.
import re, subprocess, sys, tempfile, os
D, SH = sys.argv[1], sys.argv[2]
src = open(D + '/mtk_eth_soc.c').read()

def fn(name):
    m = re.search(r'^(static )?(inline )?[a-z0-9_ ]+\*?\b' + name + r'\([^;]*?\)\n\{\n.*?^\}\n', src, re.M | re.S)
    assert m, name
    return m.group(0)

FN = ['fe_reset_dma', 'fe_max_frag_size', 'fe_max_buf_size', 'fe_fwd_config', 'fe_jumbo_config',
      'fe_vlan_slot_vid', 'fe_hw_config', 'fe_open', 'fe_stop', 'fe_set_mtu', 'fe_change_mtu', 'fe_reset_pending']
hdr = open(D + '/mtk_eth_soc.h').read()
jmb = '\n'.join(re.findall(r'^#define FE_GDM1_JMB_\w+\s+.*$', hdr, re.M))
hlen = '\n'.join(re.findall(r'^#define FE_RX_\w*HLEN\s+.*$', src, re.M))

C = r'''
#include <stdio.h>
#include <stdbool.h>
#include <stdlib.h>
#include <string.h>
typedef unsigned int u32; typedef unsigned short u16; typedef unsigned char u8;
#define BIT(n) (1u << (n))
#define DIV_ROUND_UP(a, b) (((a) + (b) - 1) / (b))
#define SKB_DATA_ALIGN(x) (((x) + 31) & ~31)	/* L1_CACHE_BYTES 32 */
struct skb_shared_info { char x[SHINFO]; };
#define NET_SKB_PAD 64
#define NET_IP_ALIGN 2
#define VLAN_ETH_HLEN 18
#define VLAN_HLEN 4
#define ETH_FCS_LEN 4
#define ETH_DATA_LEN 1500
#define PAGE_SIZE 4096
#define ENOMEM 12
#define BUG_ON(x) do { if (x) { printf("BUG_ON(%s)\n", #x); exit(1); } } while (0)
#define CONFIG_SOC_MT7621 0
#define IS_ENABLED(x) x
#define FE_FLAG_JUMBO_FRAME BIT(2)
#define FE_FLAG_RX_2B_OFFSET BIT(3)
#if defined(MT7620)
#define MAX_RX_LENGTH 2048
#define FLAGS FE_FLAG_JUMBO_FRAME
#define MAX_MTU 2048
#elif defined(RT305X)
#define MAX_RX_LENGTH 1536
#define FLAGS 0
#define MAX_MTU 1500
#elif defined(RT288X)
#define MAX_RX_LENGTH 1536
#define FLAGS FE_FLAG_JUMBO_FRAME
#define MAX_MTU 1500
#else
#define MAX_RX_LENGTH 1536
#define FLAGS FE_FLAG_JUMBO_FRAME
#define MAX_MTU 2048
#endif
''' + hlen + '\n' + jmb + r'''
#define DMA_FWD_REG 0x20
enum { FE_REG_PDMA_GLO_CFG = 1, FE_REG_DLY_INT_CFG, FE_REG_FE_DMA_VID_BASE, FE_REG_FE_RST_GL };
#define FE_RX_2B_OFFSET BIT(31)
#define FE_TX_WB_DDONE BIT(6)
#define FE_RX_DMA_BUSY BIT(3)
#define FE_TX_DMA_BUSY BIT(1)
#define FE_RX_DMA_EN BIT(2)
#define FE_TX_DMA_EN BIT(0)
typedef int spinlock_t;
struct fe_priv;
struct net_device { unsigned mtu; bool running; bool up; u8 dev_addr[6]; struct fe_priv *priv; };
struct soc { void (*set_mac)(struct fe_priv *, const u8 *); int (*fwd_config)(struct fe_priv *); int (*has_carrier)(struct fe_priv *); u32 tx_int, rx_int, pdma_glo_cfg; };
struct phy { void (*start)(struct fe_priv *); void (*stop)(struct fe_priv *); };
struct fe_priv { u32 flags; bool fe_needs_reinit, dsa_switch; struct net_device *netdev; struct soc *soc; struct phy *phy; int page_lock, rx_napi; void *rst_fe;
	unsigned long vlan_map; u16 vlan_vid[16]; struct { void *rx_dma; u16 frag_size, rx_buf_size; } rx_ring; };
static u32 fwd, glo; static int f_rx, f_busy, held, bad, napi;
static u16 fe_reg_table[8] = { 0, 1, 2, 3, 4 };
#define netdev_priv(d) ((d)->priv)
#define netif_running(d) ((d)->running)
#define test_bit(n, p) ((*(p) >> (n)) & 1)
/* the longest frame that the engine takes with the present setting, with a VLAN tag and the FCS */
static int limit(void) { return fwd & FE_GDM1_JMB_EN ? (fwd >> FE_GDM1_JMB_LEN_SHIFT) * 1024 : 1522; }
static void take(void) { if (limit() > held) held = limit(); }
static u32 fe_r32(unsigned r) { return r == DMA_FWD_REG ? fwd : 0; }
static void fe_w32(u32 v, unsigned r) { if (r == DMA_FWD_REG) { fwd = v; take(); } }
static u32 fe_reg_r32(int r) { return r == FE_REG_PDMA_GLO_CFG ? glo | (f_busy ? FE_RX_DMA_BUSY : 0) : 0; }
static struct fe_priv *P;
static void fe_reg_w32(u32 v, int r)
{
	if (r == FE_REG_FE_RST_GL && v) { held = 0; take(); }
	if (r == FE_REG_PDMA_GLO_CFG) {
		glo = v;
		if (v & FE_RX_DMA_EN) { if (held > P->rx_ring.rx_buf_size) bad++; held = 0; take(); }
	}
}
static void reset_control_assert(void *p) { (void)p; fwd = 0xc0007777; held = 0; f_busy = 0; }
static void reset_control_deassert(void *p) { (void)p; }
#define usleep_range(a, b)
#define msleep(a)
#define spin_lock_irqsave(l, f) ((void)(f), (f) = 0)
#define spin_unlock_irqrestore(l, f)
#define netif_tx_disable(d)
#define netif_start_queue(d)
#define netif_carrier_on(d)
#define rtnl_lock()
#define rtnl_unlock()
#define netdev_err(d, ...) printf(__VA_ARGS__)
#define netdev_warn(d, ...)
#define netif_alert(p, t, d, ...) printf(__VA_ARGS__)
#define fe_int_disable(m)
#define fe_int_enable(m)
static void fe_hw_set_macaddr(struct fe_priv *p, const u8 *m) { (void)p; (void)m; }
static void napi_disable(int *n) { (void)n; if (!napi) { printf("HANG napi_disable\n"); exit(1); } napi = 0; }
static void napi_enable(int *n) { (void)n; BUG_ON(napi); napi = 1; }
static int fe_init_dma(struct fe_priv *p) { if (f_rx) { f_rx--; return -ENOMEM; } BUG_ON(p->rx_ring.rx_dma); p->rx_ring.rx_dma = malloc(1); return 0; }
static void fe_free_dma(struct fe_priv *p) { free(p->rx_ring.rx_dma); p->rx_ring.rx_dma = NULL; }
static int fe_open(struct net_device *dev);
static int fe_stop(struct net_device *dev);
static void dev_close(struct net_device *d) { if (d->running) { d->running = false; fe_stop(d); } }
static int dev_open(struct net_device *d) { int e; if (d->running) return 0; d->running = true; e = fe_open(d); if (e) d->running = false; return e; }
''' + '\n'.join(fn(f) for f in FN) + r'''
static int fwd_config(struct fe_priv *p)
{
#ifdef MT7620
	(void)p; fe_w32(fe_r32(DMA_FWD_REG) & ~7, DMA_FWD_REG);
#else
	fe_fwd_config(p);
#endif
	fe_w32(fe_r32(DMA_FWD_REG) | 0x00710000, DMA_FWD_REG);	/* checksums, as read on the router */
	return 0;
}
static struct soc soc = { .fwd_config = fwd_config }; static struct phy phy;
static void nop(struct fe_priv *p) { (void)p; }
static struct net_device dev; static struct fe_priv priv; static int fail;
static void boot(bool up)
{
	free(priv.rx_ring.rx_dma); memset(&priv, 0, sizeof(priv)); memset(&dev, 0, sizeof(dev)); napi = 0; glo = 0; f_rx = f_busy = 0;
	phy.start = phy.stop = nop; P = &priv; dev.priv = &priv; dev.mtu = 1500; priv.netdev = &dev; priv.soc = &soc; priv.phy = &phy; priv.flags = FLAGS; priv.rst_fe = &priv;
	priv.rx_ring.frag_size = fe_max_frag_size(ETH_DATA_LEN); priv.rx_ring.rx_buf_size = fe_max_buf_size(priv.rx_ring.frag_size);
	reset_control_assert(NULL); fe_hw_config(&dev); if (up) dev_open(&dev);
}
static void reset(void) { f_busy = 1; fe_reset_pending(&priv); }
/* the jumbo bits, without the length when they are off: the engine ignores it then */
static u32 eff(void) { return fwd & FE_GDM1_JMB_EN ? fwd & 0xf0080000 : 0; }
static u32 want(int mtu) { u32 r; boot(false); if (mtu > 1500) fe_change_mtu(&dev, mtu); r = eff(); return r; }
static void seq(bool down, bool rst, const int *m)
{
	u32 w, last = 0; int i, n = 0;
	while (m[n]) n++;
	bad = 0; boot(true); printf("%-5s%-6s 1500", down ? "down" : "live", rst ? "reset" : "");
	for (i = 0; i < n; i++) {
		if (down) dev_close(&dev);
		fe_change_mtu(&dev, m[i]); if (down) dev_open(&dev);
		if (rst) reset();
		last = fwd; printf(" -> %d [%08x, buffers %d]", m[i], last, priv.rx_ring.rx_buf_size);
		if (limit() > priv.rx_ring.rx_buf_size) bad++;
	}
	last = eff(); w = want(m[n - 1]);
	printf(" %s%s\n", last == w ? "ok" : "WRONG LIMIT", bad ? ", TOO LONG A FRAME FOR THE BUFFERS" : ""); if (last != w || bad) fail++;
}
int main(void)
{
	static const int s[][5] = { { 2048 }, { 1518, 2048 }, { 2048, 1518, 1500, 1518 }, { 2048, 1500 }, { 1518, 2048, 1518, 1500 }, { 1400, 1500 } };
	unsigned i; int k, m, n, room = 1 << 30;

	for (i = 0; i < sizeof(s) / sizeof(*s); i++) {
		int t[5] = { 0 };
		for (k = n = 0; s[i][k]; k++) if (s[i][k] <= MAX_MTU) t[n++] = s[i][k];
		if (n) for (k = 0; k < 4; k++) seq(k & 1, k & 2, t);
	}
	/* every pair of MTUs, and every buffer against the longest frame of its MTU: two tags and the FCS */
	for (m = 68; m <= MAX_MTU; m++) {
		u32 w = want(m); int l = m + 14 + 8 + 4;
		boot(true); if (m != 1500) fe_change_mtu(&dev, m);
		if (l > priv.rx_ring.rx_buf_size || (m > 1500 && (l > limit() || limit() > priv.rx_ring.rx_buf_size))) { printf("MTU %d: frame %d limit %d buffer %d\n", m, l, limit(), priv.rx_ring.rx_buf_size); fail++; }
		if (m > 1500 && priv.rx_ring.rx_buf_size - limit() < room) room = priv.rx_ring.rx_buf_size - limit();
		for (n = 1400; n <= MAX_MTU; n += 7) { boot(true); bad = 0; fe_change_mtu(&dev, n); fe_change_mtu(&dev, m); if (eff() != w || bad) { if (fail++ < 5) printf("%d -> %d: %08x, expected %08x, too long %d\n", n, m, eff(), w, bad); } }
	}
	if (MAX_MTU > 1500) {
		for (m = 1501; m < MAX_MTU; m++) if (want(m) != want(m + 1)) printf("limit %d KiB up to MTU %d, %d KiB from %d\n", want(m) >> 28, m, want(m + 1) >> 28, m + 1);
		printf("the largest limit leaves %d bytes of the buffer\n", room);
		/* no memory: for the new buffers, and for both */
		for (k = 1; k <= 2; k++) for (n = 0; n < 2; n++) {
			int a = n ? 2048 : 1500, b = n ? 1500 : 2048; u32 w = want(a);
			boot(true); if (a != 1500) fe_change_mtu(&dev, a);
			f_rx = k; bad = 0; m = fe_change_mtu(&dev, b);
			printf("  rc %d mtu %d running %d %08x buffers %d", m, dev.mtu, dev.running, fwd, priv.rx_ring.rx_buf_size);
			if (!dev.running) dev_open(&dev);
			m = m == -ENOMEM && (int)dev.mtu == a && eff() == w && !bad && dev.running && napi; printf(" %s\n", m ? "ok" : "WRONG"); fail += !m;
		}
	}
	/* the reset work of a TX timeout runs after the device was closed */
	boot(true); dev_close(&dev); fe_reset_pending(&priv); printf("pending reset on a closed device: %s\n", napi ? "OPENED IT" : "ok"); fail += napi;
	dev_open(&dev); printf("up again\n");
	printf("%d failures\n", fail); return !!fail;
}
'''
with tempfile.TemporaryDirectory() as t:
    open(t + '/t.c', 'w').write(C); rc = 0
    for soc in 'RT3883', 'MT7620', 'RT305X', 'RT288X':
        print('=====', soc, flush=True)
        subprocess.run(['gcc', '-Wall', '-Wno-unused', '-g', '-fsanitize=address,undefined', '-fno-sanitize=shift', '-DSHINFO=' + SH, '-D' + soc, '-o', t + '/t', t + '/t.c'], check=True)
        rc |= subprocess.run([t + '/t']).returncode
sys.exit(rc)
