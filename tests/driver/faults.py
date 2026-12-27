#!/usr/bin/env python3
"""TEST ONLY: faults and accounting for rt2800eth.c, never part of a patch.

    python3 faults.py DIR       changes DIR/rt2800eth.c (a copy!), works with the driver before and after the change

/sys/module/rt2800eth/parameters:
  f_hold=N      hold back every Nth packet with a frame (N=1: all) ...
  f_hold_ms=T   ... for T ms, then compare it with its bytes at submission, and send it
  f_drop=1      do not send the held packets, only compare them
  f_unclone=N   every Nth copy of a frame fails (no memory)
  f_ops=N       the link is busy for every Nth request
  f_mtu=N       the next N changes of the MTU are refused after the driver has heard of them
  f_test=N      the next N tests with a large packet fail
  f_ctrl=N      the chip does not answer when it is told about large packets, N times
  restart=1|2   start the radio again | the chip as well
  own           counters, in the order of the enum below; write zeros to clear them
  state         what the driver believes
"""
import sys
F = sys.argv[1] + '/rt2800eth.c'; s = open(F).read(); new = 'skb_unclone' in s
def r(a, b, n=1):
    global s
    assert s.count(a) == n, (s.count(a), a[:90]); s = s.replace(a, b)

r('#define WMAC_BASE	0x10180000\n', '''#define WMAC_BASE	0x10180000
/* ---- test only ---- */
enum { O_SUB, O_DONE, O_LEFT, O_OFFSET, O_HELD, O_SENT, O_OLD, O_SPOILED, O_HELD_VALID, O_VALID, O_UNKNOWN, O_LIVING,
       O_COPY, O_NOMEM, O_OPS, O_LARGE, O_NUM };
static uint own[O_NUM]; static int own_n = O_NUM; module_param_array(own, uint, &own_n, 0644);
static int f_hold, f_hold_ms = 50, f_drop, f_unclone, f_ops, f_mtu, f_test, f_ctrl;
module_param(f_hold, int, 0644); module_param(f_hold_ms, int, 0644); module_param(f_drop, int, 0644); module_param(f_unclone, int, 0644);
module_param(f_ops, int, 0644); module_param(f_mtu, int, 0644); module_param(f_test, int, 0644); module_param(f_ctrl, int, 0644);
static uint n_hold, n_unclone, n_ops, own_starts;
static struct rt2800eth *own_p;
struct own_held { struct list_head list; struct sk_buff *skb; unsigned long until; uint start, len; u8 img[]; };
static LIST_HEAD(own_list); static DEFINE_SPINLOCK(own_lock);
static void own_work(struct work_struct *work); static DECLARE_DELAYED_WORK(own_dw, own_work);
static __maybe_unused int own_unclone(struct sk_buff *skb, gfp_t g)
{
	if (!skb_cloned(skb))
		return 0;
	if (f_unclone && !(++n_unclone % f_unclone)) {
		own[O_NOMEM]++;
		return -ENOMEM;
	}
	own[O_COPY]++;
	return skb_unclone(skb, g);
}
#define skb_unclone(s, g) own_unclone(s, g)
static int own_xmit(struct sk_buff *skb, u16 q)
{
	if (skb->protocol == htons(0x88b5) && skb->data[15] == 2 && f_ops && !(++n_ops % f_ops)) {
		own[O_OPS]++;
		return NETDEV_TX_BUSY;
	}
	if (skb->len > ETH_FRAME_LEN)
		own[O_LARGE]++;
	return __dev_direct_xmit(skb, q);
}
#define __dev_direct_xmit(s, q) own_xmit(s, q)
static int own_restart(const char *val, const struct kernel_param *kp);
static const struct kernel_param_ops own_restart_ops = { .set = own_restart };
module_param_cb(restart, &own_restart_ops, NULL, 0200);
static int own_state(char *buf, const struct kernel_param *kp);
static const struct kernel_param_ops own_state_ops = { .get = own_state };
module_param_cb(state, &own_state_ops, NULL, 0444);
''')

# hold packets back, below rt2800eth_xmit()
r('static void rt2800eth_xmit(struct rt2800eth *p, struct sk_buff *skb, u16 proto)\n{\n', '''static void own_real_xmit(struct rt2800eth *p, struct sk_buff *skb, u16 proto);
static void own_release(bool all, bool send)
{
	struct own_held *h, *n;
	LIST_HEAD(l);
	bool more;

	spin_lock_bh(&own_lock);
	list_for_each_entry_safe(h, n, &own_list, list)
		if (all || time_after_eq(jiffies, h->until))
			list_move_tail(&h->list, &l);
	more = !list_empty(&own_list);
	spin_unlock_bh(&own_lock);
	list_for_each_entry_safe(h, n, &l, list) {
		if (h->skb->len != h->len || memcmp(h->skb->data, h->img, h->len)) {
			if (!own[O_SPOILED]++) {
				pr_err("TEST SPOILED packet, type %d, now and before:\\n", h->img[15]);
				print_hex_dump(KERN_ERR, "now    ", DUMP_PREFIX_OFFSET, 16, 1, h->skb->data, 96, false);
				print_hex_dump(KERN_ERR, "before ", DUMP_PREFIX_OFFSET, 16, 1, h->img, 96, false);
			}
		}
		if (h->start != own_starts)
			own[O_OLD]++;
		if (send && !f_drop) {
			own[O_SENT]++;
			own_real_xmit(own_p, h->skb, 0x88b5);
		} else {
			kfree_skb(h->skb);
		}
		list_del(&h->list);
		kfree(h);
	}
	if (more)
		schedule_delayed_work(&own_dw, 1);
}
static void own_work(struct work_struct *work) { own_release(false, true); }

static void rt2800eth_xmit(struct rt2800eth *p, struct sk_buff *skb, u16 proto)
{
	struct own_held *h;

	if (proto == INIC_ETHERTYPE && (skb->data[15] == T_TX || skb->data[15] == T_TX_SHORT) &&
	    f_hold && !(++n_hold % f_hold)) {
		h = kmalloc(sizeof(*h) + skb->len, GFP_ATOMIC);
		if (h) {
			h->skb = skb; h->len = skb->len; h->start = own_starts; h->until = jiffies + msecs_to_jiffies(f_hold_ms);
			memcpy(h->img, skb->data, skb->len);
			own[O_HELD]++;
			spin_lock_bh(&own_lock);
			list_add_tail(&h->list, &own_list);
			spin_unlock_bh(&own_lock);
			schedule_delayed_work(&own_dw, 1);
			return;
		}
	}
	own_real_xmit(p, skb, proto);
}

static void own_real_xmit(struct rt2800eth *p, struct sk_buff *skb, u16 proto)
{
''')

# accounting
r('	/* no descriptor in memory, only these flags */\n', '	own[O_SUB]++;\n	/* no descriptor in memory, only these flags */\n')
r('	p->tx_done[ring]++;\n	rt2x00lib_dmadone(entry);\n', '	own[O_DONE]++;\n	p->tx_done[ring]++;\n	rt2x00lib_dmadone(entry);\n')
r('	rt2800eth_forget_start(p, queue, ring, p->tx_done[ring]);\n	spin_unlock_bh(&queue->tx_lock);\n', '''	rt2800eth_forget_start(p, queue, ring, p->tx_done[ring]);
	spin_unlock_bh(&queue->tx_lock);
	own[O_UNKNOWN]++;
	if (skb_cloned(rt2x00queue_get_entry(queue, Q_INDEX_DONE)->skb))
		own[O_LIVING]++;
''')
r('	rt2800eth_take_back(p, queue, ring);\n	rt2800_txdone(rt2x00dev, 1);\n', '''	{
		struct sk_buff *f = rt2x00queue_get_entry(queue, Q_INDEX_DONE)->skb;
		struct own_held *h;

		/* the chip cannot have a packet that is still held back here */
		own[O_VALID]++;
		spin_lock_bh(&own_lock);
		list_for_each_entry(h, &own_list, list)
			if (h->skb->head == f->head)
				own[O_HELD_VALID]++;
		spin_unlock_bh(&own_lock);
	}
	rt2800eth_take_back(p, queue, ring);
	rt2800_txdone(rt2x00dev, 1);
''')
r('	local_bh_enable();\n\n	kfifo_reset(&p->results);\n', '''	local_bh_enable();
	own_starts++;
	tx_queue_for_each(rt2x00dev, queue) {
		unsigned int i;

		for (i = 0; i < queue->limit; i++) {
			if (((struct rt2800eth_entry *)queue->entries[i].priv_data)->offset)
				own[O_OFFSET]++;
			if (queue->entries[i].skb)
				own[O_LEFT]++;
		}
	}
	pr_info("TEST stopped: submitted %u, done %u\\n", own[O_SUB], own[O_DONE]);

	kfifo_reset(&p->results);
''')

# the MTU
r('static bool rt2800eth_test_mtu(struct rt2800eth *p)\n{\n', '''static bool rt2800eth_test_mtu(struct rt2800eth *p)
{
	bool own_fail = f_test > 0 && f_test--;
''')
r('		ok = wait_for_completion_timeout(&p->ops_done, msecs_to_jiffies(50));\n',
  '		ok = wait_for_completion_timeout(&p->ops_done, msecs_to_jiffies(50)) && !own_fail;\n')
if new:
    r('	WRITE_ONCE(p->large, large);\n', '''	WRITE_ONCE(p->large, large);
	if (f_ctrl > 0 && p->running) {
		f_ctrl--;
		pr_info("TEST the chip does not answer\\n");
		p->dead = true;
		schedule_delayed_work(&p->boot_work, 0);
	}
''')
    r('		rt2800eth_set_large(p, false);\n		fallthrough;\n', '''		rt2800eth_set_large(p, false);
		if (f_mtu > 0) {
			f_mtu--;
			schedule_delayed_work(&p->boot_work, 0);
			return notifier_from_errno(-EBUSY);
		}
		fallthrough;
''')

r('static void rt2800eth_put_link(struct rt2800eth *p)\n{\n', '''static int own_restart(const char *val, const struct kernel_param *kp)
{
	struct rt2800eth *p = own_p;

	if (!p || !p->registered)
		return -ENODEV;
	if (*val == '2') {
		p->dead = true;
		schedule_delayed_work(&p->boot_work, 0);
	} else {
		ieee80211_restart_hw(p->hw);
	}
	return 0;
}

static int own_state(char *buf, const struct kernel_param *kp)
{
	return own_p ? sprintf(buf, "large=%d running=%d dead=%d mtu=%d\\n", own_p->large, own_p->running, own_p->dead, own_p->ndev->mtu) : 0;
}

static void rt2800eth_put_link(struct rt2800eth *p)
{
	f_hold = 0;
	cancel_delayed_work_sync(&own_dw);
	own_release(true, false);
	own_p = NULL;
''')
r('	p->dead = true;\n	platform_set_drvdata(pdev, p);\n', '	p->dead = true;\n	own_p = p;\n	platform_set_drvdata(pdev, p);\n')
open(F, 'w', newline='\n').write(s); print('instrumented the driver', 'after' if new else 'before', 'the change')
