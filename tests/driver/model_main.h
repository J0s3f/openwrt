/* TEST ONLY: the link, the chip and mac80211 around the functions of the driver, see model.py */
unsigned long jiffies = 100000;
int skbs, bufs, fail_unclone, fail_clone, n_unclone, n_nomem;
static struct rt2800eth P; static struct rt2x00_dev R; static struct data_queue Q[4]; static struct device D; static struct ieee80211_hw H; static struct net_device N;

/* every frame of mac80211: its bytes, how often it came back */
#define MAXF 20000	/* in one round */
static struct frame { u8 *img; u16 len; u8 back; } F[MAXF];
static int nf, all, spoiled, wrong, twice, changed, n_valid, n_noinfo, n_unrep, n_gone, n_living, n_living_valid, n_sent, n_short, n_busy, n_replay, n_lost_start;

/* the link: packets that are not sent yet, in the ring or in the queue, and sent ones that are not free yet */
struct pkt { struct sk_buff *skb; u8 *img; unsigned int len; bool old; };	/* old: from before the last start of the radio */
static struct pkt ring[8192], queued[8192], sent[8192]; static int nring, nqueued, nsent, busy, hold;
static struct pkt take(struct sk_buff *s) { struct pkt p = { s, malloc(s->len), s->len, false }; memcpy(p.img, s->data, s->len); return p; }
int __dev_direct_xmit(struct sk_buff *skb, u16 q) { if (busy) { n_busy++; return NETDEV_TX_BUSY; } ring[nring++] = take(skb); return 0; }
int dev_queue_xmit(struct sk_buff *skb) { queued[nqueued++] = take(skb); return 0; }

/* the chip: like host_tx() and host_tx_short() of the firmware */
static struct { u32 w[TX_START_MAX / 4]; u16 seq; bool valid; } cs[4][TX_SLOTS];
static struct { u8 b[TX_MAX]; unsigned int len, total; int seq; } part[4];
static DECLARE_KFIFO(cres, struct rt2800eth_result, 16384); static bool rings; static int lose;
static void result(int q, u16 seq, bool valid)
{
	struct rt2800eth_result r = { .sta = q << 1 | valid, .seq = seq };

	kfifo_put(&cres, r);
}
static bool old_packet; static int n_old;
/* the frame that belongs to these bytes; its number is at the end of the payload */
static void radio(int q, u16 seq, const u8 *b, unsigned int len)
{
	int n;

	memcpy(&n, b + len - 4, 4);
	if (old_packet)
		n_old++;
	else if (n < 0 || n >= nf || F[n].len != len || memcmp(F[n].img, b, len))
		wrong++;
	n_sent++;
	if (!lose || rand() % lose)
		result(q, seq, true);
}
static void chip(const u8 *p, unsigned int len)
{
	const struct inic_hdr *h = (const void *)p; int q = h->a & TX_RING, s = (h->a >> TX_SLOT_SHIFT) % TX_SLOTS; u8 b[TX_MAX];

	if (!rings || memcmp(h->eth.h_dest, P.chip_mac, 6) || h->eth.h_proto != htons(INIC_ETHERTYPE) || h->version != INIC_VERSION)
		return;
	p += ETH_HDR;
	if (h->type == T_TX_SHORT) {
		unsigned int n = TX_START(h->a);

		part[q].seq = -1; n_short++;
		if (!cs[q][s].valid || cs[q][s].seq != h->b) {
			int i;

			n_lost_start++;		/* T_STATUS, starts */
			P.start[q][s].len = 0;
			result(q, h->seq, false);
			return;
		}
		memcpy(b, cs[q][s].w, n); memcpy(b + 4, p, 4); memcpy(b + TXWI_WORDS * 4 + 22, p + 4, 2);
		memcpy(b + n, p + TX_SHORT, h->len - TX_SHORT);
		radio(q, h->seq, b, n + h->len - TX_SHORT);
		return;
	}
	if (h->a & TX_SECOND) {
		if (part[q].seq != h->seq || part[q].len + h->len != h->b) {
			result(q, h->seq, false);
			return;
		}
		memcpy(part[q].b + part[q].len, p, h->len); part[q].seq = -1;
		radio(q, h->seq, part[q].b, h->b);
		return;
	}
	if (h->a & TX_SAVE) {
		memcpy(cs[q][s].w, p, TX_START_MAX); cs[q][s].seq = h->seq; cs[q][s].valid = true;
	}
	if (h->len < h->b) {
		memcpy(part[q].b, p, h->len); part[q].len = h->len; part[q].seq = h->seq;
	} else {
		radio(q, h->seq, p, h->b);
	}
}
/* one packet leaves the link */
static void leave(struct pkt *l, int *n, int i)
{
	struct pkt p = l[i];

	memmove(l + i, l + i + 1, (--*n - i) * sizeof(*l));
	if (p.skb->len != p.len || memcmp(p.skb->data, p.img, p.len))
		spoiled++;
	else
		old_packet = p.old, chip(p.skb->data, p.len);
	free(p.img); p.img = NULL; sent[nsent++] = p;
}
static void check_held(void)
{
	int i;

	for (i = 0; i < nring; i++) if (memcmp(ring[i].skb->data, ring[i].img, ring[i].len)) spoiled++;
	for (i = 0; i < nqueued; i++) if (memcmp(queued[i].skb->data, queued[i].img, queued[i].len)) spoiled++;
}

/* rt2x00 and mac80211: they may write everywhere in the buffer of a frame that comes back */
static int number(struct sk_buff *s) { return s->frame; }
static void back(struct sk_buff *s, bool look)
{
	int n = number(s);

	if (F[n].back++)
		twice++;
	if (look) {
		if (s->len != F[n].len || memcmp(s->data, F[n].img, s->len))
			changed++;
		memset(s->head, 0xee, skb_headroom(s) + s->len);
	}
	kfree_skb(s);
}
void rt2x00lib_dmadone(struct queue_entry *e) { struct data_queue *q = e->queue; assert(e == rt2x00queue_get_entry(q, Q_INDEX_DMA_DONE)); set_bit(ENTRY_DATA_STATUS_PENDING, &e->flags); clear_bit(ENTRY_OWNER_DEVICE_DATA, &e->flags); q->index[Q_INDEX_DMA_DONE] = (q->index[Q_INDEX_DMA_DONE] + 1) % q->limit; }
static void clear_entry(struct queue_entry *e) { struct data_queue *q = e->queue; assert(e == rt2x00queue_get_entry(q, Q_INDEX_DONE) && test_bit(ENTRY_DATA_STATUS_PENDING, &e->flags)); assert(!((struct rt2800eth_entry *)e->priv_data)->offset); e->skb = NULL; e->flags = 0; q->index[Q_INDEX_DONE] = (q->index[Q_INDEX_DONE] + 1) % q->limit; q->length--; }
void rt2x00lib_txdone_noinfo(struct queue_entry *e, u32 st) { n_noinfo++; back(e->skb, true); clear_entry(e); }
void rt2x00lib_txdone_unreported(struct queue_entry *e) { n_unrep++; back(e->skb, true); clear_entry(e); }
void rt2x00lib_txdone_nomatch(struct queue_entry *e, struct txdone_entry_desc *t) { assert(t->flags == BIT(TXDONE_UNKNOWN)); kfree_skb(e->skb); clear_entry(e); }
void ieee80211_free_txskb(struct ieee80211_hw *hw, struct sk_buff *s) { n_gone++; assert(s->users == 1); back(s, false); }
void rt2800_txdone(struct rt2x00_dev *d, unsigned int quota)
{
	u32 sta; struct data_queue *q; struct queue_entry *e;

	assert(kfifo_get(&d->txstatus_fifo, &sta));
	q = rt2800eth_ring_queue(d, rt2x00_get_field32(sta, TX_STA_FIFO_PID_QUEUE)); e = rt2x00queue_get_entry(q, Q_INDEX_DONE);
	assert(test_bit(ENTRY_DATA_STATUS_PENDING, &e->flags));
	n_valid++; if (skb_cloned(e->skb)) n_living_valid++;
	back(e->skb, true); clear_entry(e);
}
static void submit(struct data_queue *q)
{
	static const int sizes[] = { 1480, 1488, 1500, 1508, 1518, 1560, 1600, 1900 };
	int kind = rand() % 20, hl, len, room = 16 + (rand() % 4 ? ETH_HDR : 0) + 4 * (rand() % 8), i, n = nf++; struct sk_buff *s; struct ieee80211_hdr *h; struct queue_entry *e;
	bool burst = rand() % 8 == 0; u8 *b; int f = fail_clone;

	assert(n < MAXF);
	hl = kind == 0 ? 16 : kind < 3 ? 24 : 28;		/* with the pad */
	len = TXWI_WORDS * 4 + hl + 8 + 4 + (kind < 3 ? rand() % 40 : rand() % 3 ? sizes[rand() % 8] - 60 + rand() % 24 : rand() % 1400);
	fail_clone = 0; s = alloc_skb(room + len + 16, 0); fail_clone = f; skb_reserve(s, room); b = skb_put(s, len);
	for (i = 0; i < len; i++) b[i] = rand();
	memset(b, 0, TXWI_WORDS * 4); b[4] = rand(); h = (void *)(b + 16); memset(h, 0, hl); memset(b + 16 + hl, 0xaa, 8);
	h->frame_control = kind == 0 ? 0x0084 : kind < 3 ? 0x00d0 : kind < 5 ? 0x0208 : 0x0288;
	if (kind == 3 || kind == 4) hl = 24;
	h->addr1[5] = rand() % 3; h->seq_ctrl = n << 4; memset(b + 16 + ALIGN(ieee80211_hdrlen(h->frame_control), 4u), 0xaa, 8);
	memcpy(b + len - 4, &n, 4); s->frame = n;
	IEEE80211_SKB_CB(s)->flags = rand() % 10 ? 0 : IEEE80211_TX_CTL_REQ_TX_STATUS; memset(get_skb_frame_desc(s), 0, sizeof(struct skb_frame_desc));
	F[n].img = malloc(len); memcpy(F[n].img, b, len); F[n].len = len;
	spin_lock_bh(&q->tx_lock);
	e = rt2x00queue_get_entry(q, Q_INDEX); assert(!e->skb); e->skb = s; e->flags = BIT(ENTRY_OWNER_DEVICE_DATA) | BIT(ENTRY_DATA_PENDING); e->last_action = jiffies;
	q->index[Q_INDEX] = (q->index[Q_INDEX] + 1) % q->limit; q->length++;
	if (!burst || q->length > q->limit - 8) rt2800eth_kick_queue(q);
	spin_unlock_bh(&q->tx_lock);
}
static void poll(void) { if (R.napi.enabled) { R.napi.scheduled = 0; rt2800eth_txdone(&R); } }
static void run(int steps)
{
	int i, k;

	for (i = 0; i < steps; i++) {
		struct data_queue *q = &Q[rand() % 4];
		struct rt2800eth_result r;

		switch (rand() % 12) {
		case 0 ... 4: for (k = rand() % 8; k--;) if (q->length < q->limit - 1) submit(q); break;
		case 5 ... 6: if (!hold) for (k = rand() % 24; k-- && nring;) leave(ring, &nring, 0); break;
		case 7: if (!hold && !busy) for (k = rand() % 8; k-- && nqueued;) leave(queued, &nqueued, 0); break;
		case 8: for (k = rand() % 24; k-- && nsent;) kfree_skb(sent[--nsent].skb); break;
		case 9: for (k = rand() % 32; k-- && kfifo_get(&cres, &r);) { kfifo_put(&P.results, r); napi_schedule(&R.napi); } break;
		case 10: poll(); break;
		case 11:
			k = rand() % 60;
			if (k == 0) jiffies += 2500, R.txstatus_timer.queued = 0, poll();	/* timeout */
			else if (k < 3) busy = !busy;			/* the link restarts */
			else if (k < 6) hold = !hold;			/* its ring stands still */
			else if (k < 7) P.large = !P.large;
			else jiffies += rand() % 20;
			break;
		}
		if (!(i % 16)) check_held();
	}
}
static void setup(void)
{
	int i, k;

	D.drvdata = &P; H.priv = &R; P.hw = &H; P.dev = &D; P.ndev = &N; P.vlan = 31; P.running = true; memcpy(P.chip_mac, "\x88\x00\x01\x02\x03\x04", 6);
	R.dev = &D; R.hw = &H; R.q = Q; R.extra_tx_headroom = 16; R.napi.enabled = 1; R.flags = BIT(DEVICE_STATE_ENABLED_RADIO);
	for (i = 0; i < 4; i++) {
		Q[i].rt2x00dev = &R; Q[i].qid = i; Q[i].limit = 126; Q[i].entries = calloc(126, sizeof(struct queue_entry)); part[i].seq = -1;
		for (k = 0; k < 126; k++) { Q[i].entries[k].queue = &Q[i]; Q[i].entries[k].entry_idx = k; Q[i].entries[k].priv_data = calloc(1, sizeof(struct rt2800eth_entry)); }
	}
}
int main(int c, char **v)
{
	int round, i, left = 0, rounds = atoi(v[1]), bad;

	setup();
	for (round = 0; round < rounds; round++) {
		srand(round + 1); rings = true; busy = hold = 0; P.large = round & 1;
		fail_unclone = round % 3 == 2 ? 3 : 0; fail_clone = round % 5 == 4 ? 30 : 0; lose = round % 4 == 3 ? 50 : 0;
		run(1500);
		/* the radio stops, with whatever is on its way */
		rt2800eth_drop_frames(&R); check_held(); rings = false;
		for (i = 0; i < 4; i++) { left += Q[i].length; Q[i].index[0] = Q[i].index[1] = Q[i].index[2] = 0; part[i].seq = -1; }
		memset(cs, 0, sizeof(cs)); kfifo_reset(&cres); R.txstatus_timer.queued = 0;
		while (nring) leave(ring, &nring, 0);
		/* the queue of the link can keep its packets until the radio runs again */
		while (nqueued && round % 2) leave(queued, &nqueued, 0);
		for (i = 0; i < nqueued; i++) queued[i].old = true;
		while (nsent) kfree_skb(sent[--nsent].skb);
		for (i = 0; i < nf; i++) { if (F[i].back != 1) left++; free(F[i].img); }
		memset(F, 0, sizeof(F)); all += nf; nf = 0;
		if (!nqueued && (skbs || bufs)) { printf("round %d: %d skbs and %d buffers left\n", round, skbs, bufs); return 1; }
	}
	bad = spoiled || wrong || twice || changed || left;
	printf("%d frames in %d rounds, the radio got %d, %d of the packets short, %d without a start, link busy %d times\n", all, rounds, n_sent, n_short, n_lost_start, n_busy);
	printf("back: %d with a result (%d of them before the link has freed the packet), %d unknown, %d unknown with a status, %d without memory\n", n_valid, n_living_valid, n_unrep, n_noinfo, n_gone);
	printf("copies %d, failed copies %d, frames from before a restart that the radio got after it %d\n", n_unclone, n_nomem, n_old);
	printf("SPOILED packets %d, WRONG frames at the radio %d, back TWICE %d, CHANGED %d, LEFT %d: %s\n", spoiled, wrong, twice, changed, left, bad ? "FAIL" : "ok");
	return bad;
}
