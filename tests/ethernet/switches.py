# TEST ONLY: the Ethernet driver as a module of its own, with a check of the DMA sizes and faults
import sys
D=sys.argv[1]; new=sys.argv[2]=='new'
F=D+'/mtk_eth_soc.c'; s=open(F).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:80]); s=s.replace(a,b)
r('#include "mdio.h"\n','''#include "mdio.h"
/* ---- test only ---- */
#include <linux/hashtable.h>
struct dm { struct hlist_node n; dma_addr_t a; size_t s; };
static DEFINE_HASHTABLE(dm_tab, 10); static DEFINE_SPINLOCK(dm_lock);
static uint dbg_maps, dbg_wrong, dbg_unknown, dbg_left; static int f_rx, f_busy;
module_param(dbg_maps, uint, 0644); module_param(dbg_wrong, uint, 0644); module_param(dbg_unknown, uint, 0644); module_param(dbg_left, uint, 0444);
module_param(f_rx, int, 0644); module_param(f_busy, int, 0644);
static dma_addr_t t_map(struct device *d, void *p, size_t s, enum dma_data_direction dir)
{
	dma_addr_t a = dma_map_single(d, p, s, dir); struct dm *m; unsigned long fl;
	if (dir != DMA_FROM_DEVICE || dma_mapping_error(d, a)) return a;
	m = kmalloc(sizeof(*m), GFP_ATOMIC); if (!m) return a;
	m->a = a; m->s = s; spin_lock_irqsave(&dm_lock, fl); hash_add(dm_tab, &m->n, a); dbg_maps++; dbg_left++; spin_unlock_irqrestore(&dm_lock, fl);
	return a;
}
static void t_unmap(struct device *d, dma_addr_t a, size_t s, enum dma_data_direction dir)
{
	struct dm *m; unsigned long fl; bool ok = false;
	if (dir == DMA_FROM_DEVICE) {
		spin_lock_irqsave(&dm_lock, fl);
		hash_for_each_possible(dm_tab, m, n, a) if (m->a == a) { if (m->s != s) { if (!dbg_wrong++) pr_err("TEST unmap of %zu bytes that were mapped with %zu\\n", s, m->s); } hash_del(&m->n); kfree(m); dbg_left--; ok = true; break; }
		if (!ok) dbg_unknown++;
		spin_unlock_irqrestore(&dm_lock, fl);
	}
	dma_unmap_single(d, a, s, dir);
}
#undef dma_map_single
#undef dma_unmap_single
#define dma_map_single(d, p, s, dir) t_map(d, p, s, dir)
#define dma_unmap_single(d, a, s, dir) t_unmap(d, a, s, dir)
''')
# the real ones inside the wrappers
s=s.replace('dma_addr_t a = dma_map_single(d, p, s, dir);','dma_addr_t a = dma_map_single_attrs(d, p, s, dir, 0);',1).replace('	dma_unmap_single(d, a, s, dir);\n}','	dma_unmap_single_attrs(d, a, s, dir, 0);\n}',1)
r('''	err = fe_alloc_rx(priv);
	if (err)
		return err;
''','''	err = fe_alloc_rx(priv);
	if (!err && f_rx > 0) {
		f_rx--;
		pr_info("TEST no memory for buffers of %d\\n", priv->rx_ring.rx_buf_size);
		return -ENOMEM;
	}
	if (err)
		return err;
''')
r('''	if (dma_cfg & (FE_TX_DMA_BUSY | FE_RX_DMA_BUSY)) {
''','''	if (dma_cfg & (FE_TX_DMA_BUSY | FE_RX_DMA_BUSY) || f_busy > 0) {
		f_busy--;
''')
r('		.name = "mtk_soc_eth",','		.name = "mtk_soc_eth_test",')
r('static int fe_probe(struct platform_device *pdev)\n{','''static struct net_device *t_dev;
/* 1: stop and open, 2: show the registers */
static int t_cmd(const char *val, const struct kernel_param *kp)
{
	struct fe_priv *priv;
	int i;

	if (!t_dev) return -ENODEV;
	priv = netdev_priv(t_dev);
	if (*val == '1') { fe_reset_pending(priv); return 0; }
	pr_info("TEST mtu %u running %d buffers %d reinit %d map %lx FWD %08x VID", t_dev->mtu, netif_running(t_dev), priv->rx_ring.rx_buf_size, priv->fe_needs_reinit, priv->vlan_map, fe_r32(DMA_FWD_REG));
	for (i = 0; i < 16; i += 2) pr_cont(" %08x", fe_r32(fe_reg_table[FE_REG_FE_DMA_VID_BASE] + i * 2));
	pr_cont("\\n");
	return 0;
}
static const struct kernel_param_ops t_ops = { .set = t_cmd };
module_param_cb(cmd, &t_ops, NULL, 0200);
static int fe_probe(struct platform_device *pdev)
{''')
r('	priv->netdev = netdev;\n','	priv->netdev = netdev; t_dev = netdev;\n')
r('	cancel_work_sync(&priv->pending_work);\n','	cancel_work_sync(&priv->pending_work); t_dev = NULL;\n')
open(F,'w').write(s); print('ok',sys.argv[2])
