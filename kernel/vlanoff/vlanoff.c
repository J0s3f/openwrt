// SPDX-License-Identifier: GPL-2.0-or-later
/* test only: turn VLAN TX offload of eth0 off (on=0) or on (on=1) */
#include <linux/module.h>
#include <linux/netdevice.h>
#include <linux/rtnetlink.h>
static int on;
module_param(on, int, 0);
static int __init v_init(void)
{
	struct net_device *d;

	rtnl_lock();
	d = __dev_get_by_name(&init_net, "eth0");
	if (d) {
		if (on)
			d->wanted_features |= NETIF_F_HW_VLAN_CTAG_TX;
		else
			d->wanted_features &= ~NETIF_F_HW_VLAN_CTAG_TX;
		netdev_update_features(d);
		pr_info("TEST VLAN offload is %s\n", d->features & NETIF_F_HW_VLAN_CTAG_TX ? "on" : "off");
	}
	rtnl_unlock();
	return -EAGAIN;
}
module_init(v_init);
MODULE_DESCRIPTION("test only: VLAN offload");
MODULE_LICENSE("GPL");
