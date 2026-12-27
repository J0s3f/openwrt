/*
 * What a saved network configuration does to the switch: the real uci.c and
 * swlib.c of swconfig, with the part behind the netlink socket (swconfig.c,
 * rtl8366_smi.c and rtl8367b.c of the kernel) rebuilt below.
 *	effect <configuration directory> verdict|others
 * host.sh replaces the netlink call in swlib_set_attr_string() by kernel_set().
 */
struct switch_attr;
struct switch_val;
static int kernel_set(struct switch_attr *attr, struct switch_val *val);

#include "swlib_test.c"
#undef DPRINTF
#include "uci.c"

#define PORTS	8
#define MC	32

static struct { int vid; unsigned member, untag; } mc[MC], v4k[4096];
static int mc_index[PORTS], vlan_on, vlan4k_on;

/* rtl8366_set_pvid(), without the replacement of unused entries */
static void set_pvid(int port, int vid)
{
	int i;

	for (i = 0; i < MC; i++)
		if (mc[i].vid == vid) {
			mc_index[port] = i;
			return;
		}
	for (i = 0; i < MC; i++)
		if (!mc[i].vid && !mc[i].member) {
			mc[i] = v4k[vid & 4095];
			mc[i].vid = vid;
			mc_index[port] = i;
			return;
		}
}

static int get_pvid(int port)
{
	return mc[mc_index[port]].vid;
}

static int set_ports(int vlan, struct switch_port *p, int n)
{
	unsigned member = 0, untag = 0;
	int i;

	if (vlan < 0 || vlan >= 4096)
		return -EINVAL;
	for (i = 0; i < n; i++) {	/* swconfig_set_vlan_ports() */
		if (p[i].id >= PORTS)
			return -EINVAL;
		if (!(p[i].flags & SWLIB_PORT_FLAG_TAGGED))
			set_pvid(p[i].id, vlan);
	}
	/* rtl8367b_is_vlan_valid() */
	if (vlan == 0 || vlan >= (vlan4k_on ? 4095 : 32))
		return -EINVAL;
	for (i = 0; i < n; i++) {	/* rtl8366_sw_set_vlan_ports() */
		member |= 1u << p[i].id;
		if (!(p[i].flags & SWLIB_PORT_FLAG_TAGGED))
			untag |= 1u << p[i].id;
		if (!get_pvid(p[i].id))
			set_pvid(p[i].id, vlan);
	}
	v4k[vlan].member = member;
	v4k[vlan].untag = untag;
	for (i = 0; i < MC; i++)
		if (mc[i].vid == vlan) {
			mc[i].member = member;
			mc[i].untag = untag;
			break;
		}
	return 0;
}

static int kernel_set(struct switch_attr *a, struct switch_val *val)
{
	if (!strcmp(a->name, "reset")) {
		memset(mc, 0, sizeof(mc));
		memset(v4k, 0, sizeof(v4k));
		memset(mc_index, 0, sizeof(mc_index));
		vlan_on = 1;
		vlan4k_on = 0;
	} else if (!strcmp(a->name, "enable_vlan")) {
		vlan_on = !!val->value.i;
		if (!vlan_on)
			vlan4k_on = 0;
	} else if (!strcmp(a->name, "enable_vlan4k")) {
		vlan4k_on = !!val->value.i;
		if (vlan4k_on)
			vlan_on = 1;
	} else if (!strcmp(a->name, "ports")) {
		return set_ports(val->port_vlan, val->value.ports, val->len);
	} else if (!strcmp(a->name, "pvid")) {
		if (val->port_vlan < 0 || val->port_vlan >= PORTS)
			return -EINVAL;
		set_pvid(val->port_vlan, val->value.i);
	}
	return 0;
}

static struct switch_attr global[] = {
	{ .atype = SWLIB_ATTR_GROUP_GLOBAL, .type = SWITCH_TYPE_NOVAL, .name = "reset", .next = &global[1] },
	{ .atype = SWLIB_ATTR_GROUP_GLOBAL, .type = SWITCH_TYPE_INT, .name = "enable_vlan", .next = &global[2] },
	{ .atype = SWLIB_ATTR_GROUP_GLOBAL, .type = SWITCH_TYPE_INT, .name = "enable_vlan4k" },
}, port_ops = { .atype = SWLIB_ATTR_GROUP_PORT, .type = SWITCH_TYPE_INT, .name = "pvid" },
   vlan_ops = { .atype = SWLIB_ATTR_GROUP_VLAN, .type = SWITCH_TYPE_PORTS, .name = "ports" };

int main(int argc, char **argv)
{
	struct switch_dev dev = { .dev_name = "switch0", .alias = "rtl8367rb", .ports = PORTS, .vlans = 4096,
				  .ops = global, .port_ops = &port_ops, .vlan_ops = &vlan_ops };
	struct uci_context *ctx = uci_alloc_context();
	struct uci_package *pkg = NULL;
	struct uci_element *e;
	int i, j, applied = 0, other = 0;

	/* rtl8366_init_vlan(): each port with the CPU, and VLAN 7 with all */
	for (i = 0; i < PORTS; i++) {
		struct switch_port p[2] = { { .id = i }, { .id = 6 } }, all[PORTS] = {};

		for (j = 0; j < PORTS; j++)
			all[j].id = j;
		set_ports(i + 1, i == 6 ? all : p, i == 6 ? PORTS : 2);
	}
	for (i = 0; i < PORTS; i++)
		set_pvid(i, i + 1);
	vlan_on = 1;

	uci_set_confdir(ctx, argv[1]);
	if (uci_load(ctx, "network", &pkg)) {
		puts("unreadable");
		return 0;
	}
	/* setup_switch() of switch.sh */
	uci_foreach_element(&pkg->sections, e) {
		struct uci_section *s = uci_to_section(e);
		const char *name = uci_lookup_option_string(ctx, s, "name");
		struct uci_option *o = uci_lookup_option(ctx, s, "name");

		if (strcmp(s->type, "switch"))
			continue;
		if (o && o->type == UCI_TYPE_LIST)
			name = list_to_element(o->v.list.next)->name;
		if (!swlib_match_name(&dev, name ? name : e->name))
			continue;
		if (!swlib_apply_from_uci(&dev, pkg))
			applied = 1;
	}

	if (!strcmp(argv[2], "others")) {
		for (i = 1; i < 4096; i++)
			if (i != 31 && v4k[i].member)
				printf("%d:%x/%x ", i, v4k[i].member, v4k[i].untag);
		for (i = 0; i < PORTS - 1; i++)
			printf("pvid%d=%d ", i, get_pvid(i));
		puts("");
		return 0;
	}
	for (i = 1; i < 4096; i++)
		if (i != 31 && (v4k[i].member & 0x80))
			other = i;
	j = applied && vlan_on && v4k[31].member == 0xc0 && v4k[31].untag == 0x80 && get_pvid(7) == 31 && !other;
	printf("%s: ", j ? "works" : "no radio");
	if (!applied) {
		puts("switch not set up");
		return 0;
	}
	printf("VLANs %s, 31='", vlan_on ? "on" : "off");
	for (i = 0; i < PORTS; i++)
		if (v4k[31].member >> i & 1)
			printf(" %d%s", i, v4k[31].untag >> i & 1 ? "" : "t");
	printf(" ', PVID of 7 %d", get_pvid(7));
	if (other)
		printf(", 7 also in %d", other);
	for (i = 0; i < PORTS - 1; i++)
		if (get_pvid(i) == 31)
			printf(", PVID of %d also 31", i);
	puts("");
	return 0;
}
