// SPDX-License-Identifier: GPL-2.0-or-later
/* test only: reads the counters of the radio firmware, cat /proc/fwstat */
#include <linux/module.h>
#include <linux/etherdevice.h>
#include <linux/if_vlan.h>
#include <linux/proc_fs.h>
#include <linux/seq_file.h>
#include <linux/random.h>
#include <linux/wait.h>
#include <linux/unaligned.h>
#define ET 0x88b5
#define N 32
static int ver = 1; module_param(ver, int, 0600);
static int vid = 31; module_param(vid, int, 0600);
static uint base = 0x1f000010; module_param(base, uint, 0600);
static int words = 12; module_param(words, int, 0600);
static uint dump; module_param(dump, uint, 0600);	/* words, binary in /proc/fwdump */
static struct net_device *nd;
static u8 chip[6];
static u16 bseq; static u32 bval[N]; static bool got, known;
static DECLARE_WAIT_QUEUE_HEAD(wq);

static int rcv(struct sk_buff *skb, struct net_device *dev, struct packet_type *pt, struct net_device *od)
{
	u8 _b[10], b2[N * 4]; const u8 *p, *q; int i, n;

	if (skb->pkt_type == PACKET_OUTGOING)
		goto done;
	p = skb_header_pointer(skb, 0, 10, _b);
	if (!p || p[0] != ver)
		goto done;
	if (!known && p[1] != 1) {
		ether_addr_copy(chip, eth_hdr(skb)->h_source);
		known = true;
	}
	if (p[1] == 3 && get_unaligned_le16(p + 2) == bseq && !got) {
		n = min(N, get_unaligned_le16(p + 4) / 4);
		q = skb_header_pointer(skb, 10, n * 4, b2);
		if (q)
			for (i = 0; i < n; i++)
				bval[i] = get_unaligned_le32(q + 4 * i);
		got = true;
		wake_up(&wq);
	}
done:
	consume_skb(skb);
	return 0;
}
static struct packet_type pt = { .type = htons(ET), .func = rcv };

static int get(struct seq_file *m, u32 base, int n, bool bin)
{
	int i, k, len = 24 + 8 * n;
	struct sk_buff *s; u8 *p;

	if (!known)
		return -EAGAIN;
	for (k = 0; k < 4; k++) {
		s = alloc_skb(LL_RESERVED_SPACE(nd) + 4 + max(len, 60), GFP_KERNEL);
		if (!s)
			return -ENOMEM;
		skb_reserve(s, LL_RESERVED_SPACE(nd) + 4);
		p = skb_put_zero(s, max(len, 60));
		if (!k) {
			got = false;
			bseq = get_random_u16();
		}
		ether_addr_copy(p, chip); ether_addr_copy(p + 6, nd->dev_addr);
		put_unaligned_be16(ET, p + 12); p[14] = ver; p[15] = 2;
		put_unaligned_le16(bseq, p + 16); put_unaligned_le16(8 * n, p + 18); put_unaligned_le16(n, p + 20);
		for (i = 0; i < n; i++)
			put_unaligned_le32(base + 4 * i, p + 24 + 8 * i);
		s->dev = nd; s->protocol = htons(ET); skb_reset_mac_header(s); skb_set_network_header(s, 14);
		__vlan_hwaccel_put_tag(s, htons(ETH_P_8021Q), vid);
		dev_queue_xmit(s);
		if (wait_event_timeout(wq, got, HZ / 10)) {
			if (bin) {
				seq_write(m, bval, 4 * n);
				return 0;
			}
			for (i = 0; i < n; i++)
				seq_printf(m, "%u ", bval[i]);
			seq_puts(m, "\n");
			return 0;
		}
	}
	return -ETIMEDOUT;
}
static int sh(struct seq_file *m, void *v) { return get(m, base, min(words, N), false); }
static int shd(struct seq_file *m, void *v)
{
	u32 i; int r;

	for (i = 0; i < dump; i += N) {
		if (seq_has_overflowed(m))
			return 0;
		r = get(m, base + 4 * i, min_t(u32, N, dump - i), true);
		if (r)
			return r;
	}
	return 0;
}
static int opd(struct inode *i, struct file *f) { return single_open_size(f, shd, NULL, 4 * dump + 4096); }
static const struct proc_ops pd = { .proc_open = opd, .proc_read = seq_read, .proc_lseek = seq_lseek, .proc_release = single_release };
static int __init in(void)
{
	nd = dev_get_by_name(&init_net, "eth0");
	if (!nd)
		return -ENODEV;
	dev_add_pack(&pt);
	proc_create_single("fwstat", 0400, NULL, sh);
	proc_create("fwdump", 0400, NULL, &pd);
	return 0;
}
static void __exit ex(void) { remove_proc_entry("fwstat", NULL); remove_proc_entry("fwdump", NULL); dev_remove_pack(&pt); dev_put(nd); }
module_init(in); module_exit(ex); MODULE_DESCRIPTION("radio firmware counters"); MODULE_LICENSE("GPL");
