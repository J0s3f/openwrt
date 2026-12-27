// SPDX-License-Identifier: GPL-2.0-or-later
/* test only: raises the MTU limit of eth0 like the Ethernet patch does */
#include <linux/module.h>
#include <linux/netdevice.h>
static int __init m_init(void)
{
	struct net_device *d = dev_get_by_name(&init_net, "eth0");

	if (!d)
		return -ENODEV;
	pr_info("n65mtu: max_mtu %u -> 2048\n", d->max_mtu);
	d->max_mtu = 2048;
	dev_put(d);
	return 0;
}
static void __exit m_exit(void) {}
module_init(m_init); module_exit(m_exit);
MODULE_LICENSE("GPL");
