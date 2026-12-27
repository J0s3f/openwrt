// SPDX-License-Identifier: GPL-2.0-or-later
/* test only: sends 200 frames of one length to the radio chip; they are counted there as bad */
#include <linux/module.h>
#include <linux/etherdevice.h>
#include <linux/if_vlan.h>
#include <linux/delay.h>
static int len = 1514; module_param(len, int, 0);
static int vlan = 3; module_param(vlan, int, 0);
static int maxmtu; module_param(maxmtu, int, 0);
static int jmb = -1; module_param(jmb, int, 0);
static int __init t_init(void)
{
	void __iomem *r = (void __iomem *)0xb0100020;
	struct net_device *d = dev_get_by_name(&init_net, "eth0"); int i;
	if (!d) return -ENODEV;
	if (maxmtu) { d->max_mtu = maxmtu; dev_put(d); return -EAGAIN; }
	if (jmb >= 0) { u32 v = __raw_readl(r), w = v & ~0xf0080000; if (jmb) w |= 0x20080000; else w |= 0xc0000000; __raw_writel(w, r); pr_info("fwd %08x -> %08x\n", v, __raw_readl(r)); dev_put(d); return -EAGAIN; }
	for (i = 0; i < 200; i++) {
		struct sk_buff *s = netdev_alloc_skb(d, len + 64); u8 *p;
		if (!s) break;
		skb_reserve(s, 32); p = skb_put_zero(s, len);
		eth_broadcast_addr(p); ether_addr_copy(p + 6, d->dev_addr);
		p[12] = 0x88; p[13] = 0xb5; p[14] = 2; p[15] = 0x7f; p[18] = 0xff; p[19] = 0xff;
		s->protocol = htons(0x88b5); skb_reset_mac_header(s); skb_set_network_header(s, 14);
		__vlan_hwaccel_put_tag(s, htons(ETH_P_8021Q), vlan); dev_queue_xmit(s); udelay(50);
	}
	dev_put(d); return -EAGAIN;
}
module_init(t_init); MODULE_DESCRIPTION("length test"); MODULE_LICENSE("GPL");
