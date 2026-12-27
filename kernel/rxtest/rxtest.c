// SPDX-License-Identifier: GPL-2.0-or-later
/* test only: hand hand-made radio packets to the stack as if eth0 got them */
#include <linux/module.h>
#include <linux/etherdevice.h>
#include <linux/if_vlan.h>
#include <linux/netdevice.h>

static char *test = "hello";
module_param(test, charp, 0);
static int vid;
module_param(vid, int, 0);
static int ver = 1;	/* version of the protocol */
module_param(ver, int, 0);

/* learn=1: use the source address of the real chip, otherwise a random one */
static int learn;
module_param(learn, int, 0);
static u8 src[ETH_ALEN];
static DECLARE_COMPLETION(seen);

static int sniff(struct sk_buff *skb, struct net_device *dev, struct packet_type *pt,
		 struct net_device *orig)
{
	if (skb->pkt_type == PACKET_OTHERHOST && !completion_done(&seen)) {
		ether_addr_copy(src, eth_hdr(skb)->h_source);
		complete(&seen);
	}
	consume_skb(skb);
	return NET_RX_SUCCESS;
}

static struct packet_type pt = { .type = htons(0x88b5), .func = sniff };

static struct sk_buff *mk(struct net_device *dev, u8 type, u16 seq, u16 len, u16 a, u16 b)
{
	struct sk_buff *skb = netdev_alloc_skb(dev, ETH_HLEN + 10 + max_t(int, len, 50));
	struct ethhdr *e;
	u8 *h;

	if (!skb)
		return NULL;
	e = skb_put_zero(skb, ETH_HLEN + 10 + max_t(int, len, 50));
	ether_addr_copy(e->h_dest, dev->dev_addr);
	if (learn)
		ether_addr_copy(e->h_source, src);
	else
		eth_random_addr(e->h_source);
	e->h_proto = htons(0x88b5);
	h = (u8 *)(e + 1);
	h[0] = ver;
	h[1] = type;
	*(__le16 *)(h + 2) = cpu_to_le16(seq);
	*(__le16 *)(h + 4) = cpu_to_le16(len);
	*(__le16 *)(h + 6) = cpu_to_le16(a);
	*(__le16 *)(h + 8) = cpu_to_le16(b);
	skb->protocol = eth_type_trans(skb, dev);
	if (vid)
		__vlan_hwaccel_put_tag(skb, htons(ETH_P_8021Q), vid);
	return skb;
}

static int __init t_init(void)
{
	struct net_device *dev = dev_get_by_name(&init_net, "eth0");
	struct sk_buff *a, *b = NULL;

	if (!dev)
		return -ENODEV;
	if (learn) {
		dev_add_pack(&pt);
		wait_for_completion_timeout(&seen, 3 * HZ);
		dev_remove_pack(&pt);
		if (is_zero_ether_addr(src))
			pr_info("rxtest: no packet of the chip seen\n");
	}
	pr_info("rxtest: %s vid %d learn %d\n", test, vid, learn);
	if (!strcmp(test, "frag")) {
		a = mk(dev, 0x11, 7, 6 + 100, 0, 200);		/* first part, 200 in all */
		b = mk(dev, 0x11, 7, 6 + 1400, 100, 1500);	/* second part says 1500 */
	} else if (!strcmp(test, "stat_long")) {	/* more results than the packet has */
		a = mk(dev, 0x12, 1, 8, 1000, 0);
		b = mk(dev, 0x12, 2, 16, 3, 0);
	} else if (!strcmp(test, "stat_alien")) {	/* results of frames that nobody sent */
		int i;

		a = mk(dev, 0x12, 1, 8 + 8 * 40, 40, 0);
		for (i = 0; a && i < 40; i++) {
			__le32 *r = (__le32 *)(a->data + 10 + 8 + 8 * i);

			r[0] = cpu_to_le32(0x21 | (i & 3) << 1 | 1 << 8);
			r[1] = cpu_to_le32(0x7000 + 0x333 * i);
		}
	} else if (!strcmp(test, "stat_starts")) {	/* the chip has lost all starts */
		a = mk(dev, 0x12, 1, 8, 0, 0);
		if (a)
			*(__le32 *)(a->data + 10 + 4) = cpu_to_le32(~0);
	} else {
		a = mk(dev, 0x01, 1, 32, 0, 0);
	}
	local_bh_disable();
	if (a)
		netif_receive_skb(a);
	if (b)
		netif_receive_skb(b);
	local_bh_enable();
	pr_info("rxtest: survived\n");
	dev_put(dev);
	return -EAGAIN;		/* do not stay loaded */
}
module_init(t_init);
MODULE_DESCRIPTION("receive test");
MODULE_LICENSE("GPL");
