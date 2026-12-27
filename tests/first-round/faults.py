# TEST ONLY: fault injection and accounting for rt2800eth.c, never part of a patch
import sys
F=sys.argv[1]+'/rt2800eth.c'; s=open(F).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a[:90]); s=s.replace(a,b)
r('#define FIRMWARE_RT3352	"rt3352-radio.bin"\n','''#define FIRMWARE_RT3352	"rt3352-radio.bin"
/* ---- test only ---- */
enum { D_SUB, D_DONE, D_UNKNOWN, D_VALID, D_BADID, D_WCID, D_NOSTART, D_OFFSET, D_LEFT, D_STALE, D_SHORT, D_FULL, D_ALLOC, D_WIRE, D_STATUS, D_STARTS, D_NUM };
static uint dbg[D_NUM]; static int dbg_n = D_NUM;
module_param_array(dbg, uint, &dbg_n, 0644);
static int f_reg, f_on, f_hello, f_alloc, f_wire, f_status, f_save, f_big;
module_param(f_reg, int, 0644); module_param(f_on, int, 0644); module_param(f_hello, int, 0644);
module_param(f_alloc, int, 0644); module_param(f_wire, int, 0644); module_param(f_status, int, 0644); module_param(f_save, int, 0644); module_param(f_big, int, 0644);
static uint n_alloc, n_wire, n_status;
static struct rt2800eth *dbg_p;
static bool dbg_fail(void) { if (f_alloc && !(++n_alloc % f_alloc)) { dbg[D_ALLOC]++; return true; } return false; }
static inline struct sk_buff *dbg_clone(struct sk_buff *skb, gfp_t g) { return dbg_fail() ? NULL : skb_clone(skb, g); }
#define skb_clone(s, g) dbg_clone(s, g)
static int dbg_restart(const char *val, const struct kernel_param *kp);
static const struct kernel_param_ops dbg_restart_ops = { .set = dbg_restart };
module_param_cb(restart, &dbg_restart_ops, NULL, 0200);
''')
r('''	u16 offset;			/* 0: nothing saved */
};
''','''	u16 offset;			/* 0: nothing saved */
	u16 dseq; bool dlost;
};
''')
r('''	skb->dev = p->ndev;
	skb->protocol = htons(proto);
''','''	if (proto == INIC_ETHERTYPE && (skb->data[15] == T_TX || skb->data[15] == T_TX_SHORT)) {
		u16 a = skb->data[20] | skb->data[21] << 8;
		bool save = skb->data[15] == T_TX && !(a & TX_SECOND) && a & TX_SAVE;

		dbg[skb->data[15] == T_TX ? D_FULL : D_SHORT]++;
		if ((f_wire && !(++n_wire % f_wire)) || (f_save > 0 && save)) {
			if (f_save > 0 && save)
				f_save--;
			dbg[D_WIRE]++;
			dbg_lost = true;
			kfree_skb(skb);
			return;
		}
	}
	skb->dev = p->ndev;
	skb->protocol = htons(proto);
''')
r('static void rt2800eth_xmit(struct rt2800eth *p,','static bool dbg_lost;\nstatic void rt2800eth_xmit(struct rt2800eth *p,')
r('''		if (p->dead || rt2800eth_send_entry(p, entry, ring, seq)) {
''','''		((struct rt2800eth_entry *)entry->priv_data)->dseq = seq;
		dbg_lost = false;
		if (p->dead || rt2800eth_send_entry(p, entry, ring, seq)) {
			dbg_lost = true;
''')
r('''			failed = true;
		}
	}
''','''			failed = true;
		}
		((struct rt2800eth_entry *)entry->priv_data)->dlost = dbg_lost;
	}
''')
r('''	/* no descriptor in memory, only these flags */
''','''	dbg[D_SUB]++;
	/* no descriptor in memory, only these flags */
''')
r('''	p->tx_done[ring]++;
	rt2x00lib_dmadone(entry);
''','''	dbg[D_DONE]++;
	p->tx_done[ring]++;
	rt2x00lib_dmadone(entry);
''')
r('''	entry = rt2800eth_take_back(p, queue, ring);
	hdr =''','''	dbg[D_UNKNOWN]++;
	entry = rt2800eth_take_back(p, queue, ring);
	hdr =''')
r('''	/* it takes the first frame of the queue, and now this is the right one */
''','''	{
		struct queue_entry *e = rt2x00queue_get_entry(queue, Q_INDEX_DONE);
		struct rt2800eth_entry *pr = e->priv_data;
		u32 w1 = le32_to_cpu(*(__le32 *)(e->skb->data + 4));

		if (pr->offset)
			w1 = 0;
		dbg[D_VALID]++;
		if (pr->dseq != res->seq || pr->dlost)
			dbg[D_BADID]++;
		if (!pr->offset && rt2x00_get_field32(w1, TXWI_W1_WIRELESS_CLI_ID) !=
		    rt2x00_get_field32(res->sta, TX_STA_FIFO_WCID))
			dbg[D_WCID]++;
	}
	/* it takes the first frame of the queue, and now this is the right one */
''')
r('''	/* too late, this frame has been given up */
	if (''','''	if ((s16)(res->seq - p->tx_done[ring]) < 0)
		dbg[D_STALE]++;
	/* too late, this frame has been given up */
	if (''')
r('''		spin_lock(&queue->tx_lock);
		p->start[i /''','''		dbg[D_NOSTART]++;
		spin_lock(&queue->tx_lock);
		p->start[i /''')
r('''		if (smp_load_acquire(&p->running))
			rt2800eth_status(p, skb, &h);
''','''		if (f_status && !(++n_status % f_status)) {
			dbg[D_STATUS]++;
			break;
		}
		if (smp_load_acquire(&p->running))
			rt2800eth_status(p, skb, &h);
''')
r('''	local_bh_enable();

	kfifo_reset(&p->results);
''','''	local_bh_enable();
	tx_queue_for_each(rt2x00dev, queue) {
		unsigned int i;

		if (queue->length || p->tx_seq[rt2x00_ac_to_hwq(queue->qid)] != p->tx_done[rt2x00_ac_to_hwq(queue->qid)])
			dbg[D_LEFT]++;
		for (i = 0; i < queue->limit; i++) {
			if (((struct rt2800eth_entry *)queue->entries[i].priv_data)->offset)
				dbg[D_OFFSET]++;
			if (queue->entries[i].skb)
				dbg[D_LEFT]++;
		}
	}
	pr_info("TEST stopped: submitted %u done %u unknown %u left %u offsets %u\\n", dbg[D_SUB], dbg[D_DONE], dbg[D_UNKNOWN], dbg[D_LEFT], dbg[D_OFFSET]);

	kfifo_reset(&p->results);
''')
r('''		ret = rt2800_enable_radio(rt2x00dev);
	}
''','''		ret = rt2800_enable_radio(rt2x00dev);
		if (f_on > 0) {
			f_on--;
			pr_info("TEST enabling fails, running %d\\n", p->running);
			ret = -EIO;
		}
	}
	dbg[D_STARTS]++;
''')
r('''	/* rt2x00 does not turn off what did not start */
	if (ret)
		rt2800eth_disable_radio(rt2x00dev);
''','''	/* rt2x00 does not turn off what did not start */
	if (ret)
		rt2800eth_disable_radio(rt2x00dev);
	if (ret)
		pr_info("TEST after the failure: running %d FW_CTRL %x\\n", p->running, rt2800eth_read(p, FW_CTRL));
''')
r('''	hw = ieee80211_alloc_hw(sizeof(struct rt2x00_dev), &rt2800eth_mac80211_ops);
''','''	dbg_p = p;
	if (f_reg > 0) {
		f_reg--;
		pr_info("TEST registration fails\\n");
		return -ENOMEM;
	}
	hw = ieee80211_alloc_hw(sizeof(struct rt2x00_dev), &rt2800eth_mac80211_ops);
''')
r('''				/* the ROM is not running any more, so start over */
''','''				if (f_hello > 0 && ev == BOOT_EV_ACK && seq == 2) {
					f_hello--;
					pr_info("TEST late greeting\\n");
					ev = BOOT_EV_HELLO;
				}
				/* the ROM is not running any more, so start over */
''')
r('''static int rt2800eth_probe(struct platform_device *pdev)
''','''/* 1: only the radio, 2: the chip as well */
static int dbg_restart(const char *val, const struct kernel_param *kp)
{
	struct rt2800eth *p = dbg_p;
	struct data_queue *queue;

	if (!p || !p->registered)
		return -ENODEV;
	tx_queue_for_each(((struct rt2x00_dev *)p->hw->priv), queue)
		pr_info("TEST restart %c: queue %d has %d\\n", *val, queue->qid, queue->length);
	if (*val == '2') {
		p->dead = true;
		schedule_delayed_work(&p->boot_work, 0);
	} else {
		ieee80211_restart_hw(p->hw);
	}
	return 0;
}

static int rt2800eth_probe(struct platform_device *pdev)
''')
open(F,'w').write(s); print('instrumented')
