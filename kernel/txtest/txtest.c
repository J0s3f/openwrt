// SPDX-License-Identifier: GPL-2.0-or-later
/* test only: send a forged register request to the radio chip */
#include <linux/module.h>
#include <linux/delay.h>
#include <linux/etherdevice.h>
#include <linux/if_vlan.h>
#include <linux/netdevice.h>
#include <linux/unaligned.h>

static int vid = 31;
module_param(vid, int, 0);
static int ver = 1;	/* version of the protocol */
module_param(ver, int, 0);
/* learn=1: send to the address of the real chip, otherwise to a random one */
static int learn;
module_param(learn, int, 0);
static u8 chip[ETH_ALEN], fake[ETH_ALEN];
static int answers;
static DECLARE_COMPLETION(seen);

static int sniff(struct sk_buff *skb, struct net_device *dev, struct packet_type *pt,
		 struct net_device *orig)
{
	u8 type = 0;

	skb_copy_bits(skb, 1, &type, 1);
	if (type == 3 && ether_addr_equal(eth_hdr(skb)->h_dest, fake))
		answers++;
	else if (skb->pkt_type == PACKET_OTHERHOST && !completion_done(&seen)) {
		ether_addr_copy(chip, eth_hdr(skb)->h_source);
		complete(&seen);
	}
	consume_skb(skb);
	return NET_RX_SUCCESS;
}

static struct packet_type pt = { .type = htons(0x88b5), .func = sniff };

static int __init t_init(void)
{
	struct net_device *dev = dev_get_by_name(&init_net, "eth0");
	struct sk_buff *skb;
	struct ethhdr *e;
	int i;
	u8 *h;

	if (!dev)
		return -ENODEV;
	eth_random_addr(fake);
	dev_add_pack(&pt);
	if (!wait_for_completion_timeout(&seen, 3 * HZ))
		pr_info("txtest: no packet of the chip seen\n");
	if (!learn)
		eth_random_addr(chip);
	for (i = 0; i < 3; i++) {
		skb = netdev_alloc_skb(dev, 128);
		if (!skb)
			break;
		skb_reserve(skb, 32);
		e = skb_put_zero(skb, 60);
		ether_addr_copy(e->h_dest, chip);
		ether_addr_copy(e->h_source, fake);
		e->h_proto = htons(0x88b5);
		h = (u8 *)(e + 1);
		h[0] = ver;			/* version */
		h[1] = 2;			/* T_OPS */
		put_unaligned_le16(0x7700 + i, h + 2);
		put_unaligned_le16(8, h + 4);	/* one read of FW_CTRL */
		put_unaligned_le16(1, h + 6);
		put_unaligned_le16(1, h + 8);
		put_unaligned_le32(0x1f000000, h + 10);
		skb_reset_mac_header(skb);
		skb_set_network_header(skb, ETH_HLEN);
		skb->protocol = e->h_proto;
		skb->dev = dev;
		__vlan_hwaccel_put_tag(skb, htons(ETH_P_8021Q), vid);
		dev_queue_xmit(skb);
	}
	msleep(500);
	dev_remove_pack(&pt);
	pr_info("txtest: sent %d to a %s address, %d answers\n", i, learn ? "real" : "random", answers);
	dev_put(dev);
	return -EAGAIN;
}
module_init(t_init);
MODULE_DESCRIPTION("transmit test");
MODULE_LICENSE("GPL");
