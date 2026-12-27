// SPDX-License-Identifier: GPL-2.0-or-later
/* test only: listens to and loads the link between host and radio chip */
#include <linux/module.h>
#include <linux/etherdevice.h>
#include <linux/if_vlan.h>
#include <linux/proc_fs.h>
#include <linux/seq_file.h>
#include <linux/ktime.h>
#include <linux/random.h>
#include <linux/rtnetlink.h>
#include <linux/wait.h>
#define ET 0x88b5
static int ver = 1; module_param(ver, int, 0600);
static int vid = 31; module_param(vid, int, 0600);
static struct net_device *nd;
static u8 chip[6];
/* tap */
static bool tap;
static u32 cnt[2][256][4], bytes[2][256];	/* dir, type, size class */
static u32 rtt[24]; static u64 rtt_sum; static u32 rtt_n, rtt_max;
static u16 oseq; static ktime_t ot; static bool owait;
static struct { u32 a, n; } adr[96];
static u32 sth[33], rep;
static ktime_t t0;
static DEFINE_SPINLOCK(lk);
static u8 sta[6]; module_param_array(sta, byte, NULL, 0600);
/* power save of the client against failed frames; [0] awake, [1] asleep */
static bool pm, any; static ktime_t pmt, lastrx; static u32 pmn, okn[2], bad[2], slp[16], sil[16], silok[16], badrun, runs[8]; static u64 slpus;
static int lg(u32 us) { return us < 64 ? 0 : min(15, ilog2(us) - 5); }
static void psrx(const u8 *h)
{
	ktime_t n = ktime_get(); bool x = h[1] & 0x10;
	if (memcmp(h + 10, sta, 6)) return;
	lastrx = n;
	if (any && x == pm) return;
	if (any && pm) { u32 us = ktime_us_delta(n, pmt); slpus += us; slp[lg(us)]++; }
	if (x) pmn++;
	any = true; pm = x; pmt = n;
}
static void psst(u32 v)
{
	int g = lg(ktime_us_delta(ktime_get(), lastrx));
	if (!(v & 0x80) || (v >> 8 & 255) == 255) return;
	if (v & 0x20) { okn[pm]++; silok[g]++; if (badrun) runs[min(7, ilog2(badrun))]++; badrun = 0; }
	else { bad[pm]++; sil[g]++; badrun++; }
}
/* bench */
static DECLARE_WAIT_QUEUE_HEAD(wq);
static u16 bseq; static u32 bval[8]; static int bgot;
static u32 gen_n, gen_b; static ktime_t gen_first, gen_last;
static char res[1024];

static int cls(int l) { return l <= 64 ? 0 : l <= 256 ? 1 : l <= 1024 ? 2 : 3; }

static int rcv(struct sk_buff *skb, struct net_device *dev, struct packet_type *pt, struct net_device *od)
{
	bool out = skb->pkt_type == PACKET_OUTGOING;
	const u8 *p; u8 _b[60]; unsigned long f; int len, off; u8 t; u32 us, i; u16 seq;

	if (skb->protocol != htons(ET)) goto done;
	off = out ? skb_network_offset(skb) : 0;
	p = skb_header_pointer(skb, off, 24, _b);
	if (!p) goto done;
	len = skb->len - off + 14; t = p[1]; seq = p[2] | p[3] << 8;
	spin_lock_irqsave(&lk, f);
	if (!out && t == 3 && seq == bseq && !bgot) {
		int n = min(8, (p[4] | p[5] << 8) / 4);
		u8 b2[32]; const u8 *q = skb_header_pointer(skb, off + 10, n * 4, b2);
		if (q) for (i = 0; i < n; i++) bval[i] = q[4*i] | q[4*i+1] << 8 | q[4*i+2] << 16 | (u32)q[4*i+3] << 24;
		bgot = 1; wake_up(&wq);
	}
	if (!out && t == 1) { u8 b4[24]; const u8 *q = skb_header_pointer(skb, off + 10, 24, b4); static int hn; if (q && hn++ < 6) print_hex_dump(KERN_INFO, "HELLO ", 0, 32, 4, q, 24, false); }
	if (!out && t == 0x7f) { gen_last = ktime_get(); if (!gen_n++) gen_first = gen_last; gen_b += len; }
	if (tap) {
		cnt[out][t][cls(len)]++; bytes[out][t] += len;
		if (out && t == 2) {
			u32 a = p[10] | p[11] << 8 | p[12] << 16 | (u32)p[13] << 24;
			if (owait && seq == oseq) rep++;
			else { oseq = seq; ot = ktime_get(); owait = true; }
			for (i = 0; i < 95 && adr[i].n && adr[i].a != a; i++);
			adr[i].a = a; adr[i].n++;
		} else if (!out && t == 3 && owait && seq == oseq) {
			us = ktime_us_delta(ktime_get(), ot); owait = false;
			rtt[min(23, us < 400 ? us / 25 : 16 + ilog2(us / 400))]++; rtt_sum += us; rtt_n++;
			if (us > rtt_max) rtt_max = us;
		} else if (!out && t == 0x12) {
			u8 b3[4]; const u8 *q; int k = min(32, p[6] | p[7] << 8);
			sth[k]++;
			for (i = 0; i < k; i++) { q = skb_header_pointer(skb, off + 22 + 4 * i, 4, b3); if (q) psst(q[0] | q[1] << 8 | q[2] << 16 | (u32)q[3] << 24); }
		} else if (!out && t == 0x11 && !(p[6] | p[7])) {
			u8 b3[16]; const u8 *q = skb_header_pointer(skb, off + 32, 16, b3);
			if (q) psrx(q);
		}
	}
	spin_unlock_irqrestore(&lk, f);
done:
	kfree_skb(skb); return 0;
}
static struct packet_type pt = { .type = htons(ETH_P_ALL), .func = rcv };

static struct sk_buff *mk(int len, u8 type, u16 seq, u16 dl, u16 a, u16 b)
{
	struct sk_buff *s = alloc_skb(LL_RESERVED_SPACE(nd) + 4 + max(len, 60), GFP_KERNEL); u8 *p;
	if (!s) return NULL;
	skb_reserve(s, LL_RESERVED_SPACE(nd) + 4); p = skb_put_zero(s, max(len, 60));
	memcpy(p, chip, 6); memcpy(p + 6, nd->dev_addr, 6); p[12] = ET >> 8; p[13] = ET & 255; p[14] = ver; p[15] = type;
	put_unaligned_le16(seq, p + 16); put_unaligned_le16(dl, p + 18); put_unaligned_le16(a, p + 20); put_unaligned_le16(b, p + 22);
	s->dev = nd; s->protocol = htons(ET); s->priority = TC_PRIO_CONTROL; skb_reset_mac_header(s); skb_set_network_header(s, 14);
	__vlan_hwaccel_put_tag(s, htons(ETH_P_8021Q), vid); return s;
}
/* n read operations from address a (or one write), returns 0 if answered */
static int ops(u32 a, u32 v, int n)
{
	struct sk_buff *s; int i, k;
	for (k = 0; k < 3; k++) {
		s = mk(24 + 8 * n, 2, bseq + 1, 8 * n, n, 0); if (!s) return -1;
		for (i = 0; i < n; i++) { put_unaligned_le32(a + 4 * i, s->data + 24 + 8 * i); put_unaligned_le32(v, s->data + 28 + 8 * i); }
		if (!k) { bgot = 0; bseq++; smp_wmb(); }
		dev_queue_xmit(s);
		if (wait_event_timeout(wq, bgot, HZ / 20)) return 0;
	}
	return -1;
}
/* list of operations in one packet: chip runs them back to back */
static int batch(const u32 *w, int words, int n)
{
	struct sk_buff *s; int i, k;
	for (k = 0; k < 3; k++) {
		s = mk(24 + 4 * words, 2, bseq + 1, 4 * words, n, 0); if (!s) return -1;
		for (i = 0; i < words; i++) put_unaligned_le32(w[i], s->data + 24 + 4 * i);
		if (!k) { bgot = 0; bseq++; smp_wmb(); }
		dev_queue_xmit(s);
		if (wait_event_timeout(wq, bgot, HZ / 20)) return 0;
	}
	return -1;
}
#define MAC 0x10180000
/* bit 0: stop the transmitter first, bit 1: 1 ms before the amplifiers come back */
static int vco(int f)
{
	u32 w[40], pin, sys; int n = 0, k = 0;
#define O(a, v) (w[n++] = (a), w[n++] = (v), k++)
#define PO(a, v, m, us) (O((a) | 2, v), w[n++] = (m), w[n++] = (us))
	if (ops(MAC + 0x1328, 0, 1)) return -1;
	pin = bval[0];
	if (ops(MAC + 0x1004, 0, 1)) return -1;
	sys = bval[0];
	if (f & 1) { O((MAC + 0x1004) | 1, sys & ~4); PO(MAC + 0x1200, 0, 1, 8000); }
	PO(MAC + 0x500, 0, 0x20000, 5000);
	O((MAC + 0x1328) | 1, pin & 0xfcfffff0);
	O((MAC + 0x500) | 1, 0x30398);
	PO(MAC + 0x500, 0, 0x20000, 5000);
	if (f & 2) { PO(MAC + 0x1000, 0xffffffff, 0, 1000); batch(w, n, k); n = k = 0; }
	O((MAC + 0x1328) | 1, pin | 0xa);
	if (f & 1) O((MAC + 0x1004) | 1, sys | 4);
	O(MAC + 0x1328, 0);
	return batch(w, n, k);
}
static ssize_t wr(struct file *f, const char __user *u, size_t n, loff_t *o)
{
	char b[64] = ""; u32 x = 0, y = 0, z = 0, i, c0, lost = 0, r[8]; ktime_t t; u64 us; int k;
	if (copy_from_user(b, u, min(n, sizeof(b) - 1))) return -EFAULT;
	if (!strncmp(b, "tap1", 4)) { spin_lock_irq(&lk); memset(cnt, 0, sizeof(cnt)); memset(bytes, 0, sizeof(bytes)); memset(rtt, 0, sizeof(rtt)); memset(adr, 0, sizeof(adr)); memset(sth, 0, sizeof(sth)); any = pm = false; pmn = badrun = 0; slpus = 0; lastrx = ktime_get(); memset(okn, 0, 8); memset(bad, 0, 8); memset(slp, 0, 64); memset(sil, 0, 64); memset(silok, 0, 64); memset(runs, 0, 32); rtt_sum = rtt_n = rtt_max = rep = 0; owait = false; t0 = ktime_get(); tap = true; spin_unlock_irq(&lk); return n; }
	if (!strncmp(b, "tap0", 4)) { tap = false; t0 = ktime_sub(ktime_get(), t0); return n; }
	bseq = get_random_u16();
	if (sscanf(b, "tx %u %u", &x, &y) == 2) {		/* sink: bad T_TX frames, counted as TXDROP */
		if (ops(0x1f000018, 0, 1)) goto na;
		c0 = bval[0]; t = ktime_get();
		for (i = 0; i < y; i++) {
			struct sk_buff *s = mk(x, 0x10, i, x - 24, 0, 0); if (s) dev_queue_xmit(s);
			if (i % 96 == 95 && ops(0x1f000018, 0, 1)) lost++;
		}
		if (ops(0x1f000018, 0, 1)) goto na;
		us = ktime_us_delta(ktime_get(), t);
		snprintf(res, sizeof(res), "tx len=%u sent=%u arrived=%u %llu us, %u packets/s, %u kbit/s, silent=%u\n", x, y, bval[0] - c0, us, (u32)div64_u64((u64)y * 1000000, us), (u32)div64_u64((u64)(bval[0] - c0) * x * 8000, us), lost);
		return n;
	}
	if (sscanf(b, "rtt %u %u", &x, &y) == 2) {		/* x requests with y reads */
		u32 mx = 0, mn = ~0; u64 sum = 0;
		for (i = 0; i < x; i++) { t = ktime_get(); if (ops(0x10000000, 0, y)) lost++; k = ktime_us_delta(ktime_get(), t); sum += k; mx = max_t(u32, mx, k); mn = min_t(u32, mn, k); }
		snprintf(res, sizeof(res), "rtt %u reads per request: mean %llu us min %u max %u lost %u\n", y, div_u64(sum, x), mn, mx, lost);
		return n;
	}
	if (sscanf(b, "gen %u %u", &x, &y) == 2) {		/* chip sends y frames of x bytes */
		gen_n = gen_b = 0;
		if (ops(0x1f000080 | 1, x << 16 | y, 1)) goto na;
		msleep(1500); us = ktime_us_delta(gen_last, gen_first);
		snprintf(res, sizeof(res), "gen len=%u requested=%u arrived=%u bytes=%u %llu us, %u kbit/s\n", x, y, gen_n, gen_b, us, us ? (u32)div64_u64((u64)gen_b * 8000, us) : 0);
		return n;
	}
	if (sscanf(b, "r %x %u", &x, &y) == 2) {
		if (ops(x, 0, min(y, 8u))) goto na;
		memcpy(r, bval, 32); for (i = 0, k = 0; i < min(y, 8u); i++) k += snprintf(res + k, sizeof(res) - k, "%u ", r[i]); snprintf(res + k, sizeof(res) - k, "\n"); return n;
	}
	if (!strncmp(b, "vco", 3)) { t = ktime_get(); if (vco(b[3] - 48)) goto na; snprintf(res, sizeof(res), "vco %lld us pin %x st %x\n", ktime_us_delta(ktime_get(), t), bval[0], bval[1]); return n; }
	if (sscanf(b, "w %x %x", &x, &z) == 2) { if (ops(x | 1, z, 1)) goto na; snprintf(res, sizeof(res), "ok\n"); return n; }
	return -EINVAL;
na:	snprintf(res, sizeof(res), "no answer\n"); return n;
}
static int sh(struct seq_file *m, void *v)
{
	int d, t, i;
	if (*res) { seq_puts(m, res); *res = 0; return 0; }
	seq_printf(m, "duration %lld ms\n", ktime_to_ms(tap ? ktime_sub(ktime_get(), t0) : t0));
	for (d = 0; d < 2; d++) for (t = 0; t < 256; t++) if (bytes[d][t])
		seq_printf(m, "%s type %02x: <=64 %u, <=256 %u, <=1024 %u, large %u, bytes %u\n", d ? "to chip" : "from chip", t, cnt[d][t][0], cnt[d][t][1], cnt[d][t][2], cnt[d][t][3], bytes[d][t]);
	seq_printf(m, "registers: n=%u mean %u us max %u us retries %u\ndistribution:", rtt_n, rtt_n ? (u32)div_u64(rtt_sum, rtt_n) : 0, rtt_max, rep);
	for (i = 0; i < 24; i++) if (rtt[i]) { if (i < 16) seq_printf(m, " %d-%d:%u", i * 25, i * 25 + 25, rtt[i]); else seq_printf(m, " from%d:%u", 400 << (i - 16), rtt[i]); }
	seq_puts(m, "\naddresses:"); for (i = 0; i < 96; i++) if (adr[i].n) seq_printf(m, " %x:%u", adr[i].a, adr[i].n);
	seq_puts(m, "\nstatus per report:"); for (i = 0; i < 33; i++) if (sth[i]) seq_printf(m, " %d:%u", i, sth[i]);
	seq_printf(m, "\nsleep bit: %u times, together %llu ms; frames awake ok %u failed %u, asleep ok %u failed %u\nsleep time:", pmn, div_u64(slpus, 1000), okn[0], bad[0], okn[1], bad[1]);
	for (i = 0; i < 16; i++) if (slp[i]) seq_printf(m, " <%dus:%u", 64 << i, slp[i]);
	seq_puts(m, "\nsilent since the last receive, failed:"); for (i = 0; i < 16; i++) if (sil[i]) seq_printf(m, " <%dus:%u", 64 << i, sil[i]);
	seq_puts(m, "\n   ok:"); for (i = 0; i < 16; i++) if (silok[i]) seq_printf(m, " <%dus:%u", 64 << i, silok[i]);
	seq_puts(m, "\nbursts of failures (length from):"); for (i = 0; i < 8; i++) if (runs[i]) seq_printf(m, " %d:%u", 1 << i, runs[i]);
	seq_puts(m, "\n"); return 0;
}
static int op(struct inode *i, struct file *f) { return single_open_size(f, sh, NULL, 16384); }
static const struct proc_ops po = { .proc_open = op, .proc_read = seq_read, .proc_lseek = seq_lseek, .proc_release = single_release, .proc_write = wr };
static int __init in(void)
{
	nd = dev_get_by_name(&init_net, "eth0"); if (!nd) return -ENODEV;
	eth_broadcast_addr(chip); pt.dev = nd; dev_add_pack(&pt); proc_create("inicmeas", 0600, NULL, &po); return 0;
}
static void __exit ex(void) { remove_proc_entry("inicmeas", NULL); dev_remove_pack(&pt); synchronize_net(); dev_put(nd); }
module_init(in); module_exit(ex); MODULE_DESCRIPTION("inic link measurement"); MODULE_LICENSE("GPL");
