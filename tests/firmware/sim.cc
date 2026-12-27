/*
 * The complete radio firmware (main.c, unchanged except for prep.py) against models of
 * the Ethernet rings, the DMA engine, packet memory and transmitter of the radio, and
 * the host. Every value of TX_STA_FIFO has a label in its rate field (bits 16 to 31).
 * The firmware passes it on without looking at it, so the host side of the test knows
 * for which frame the hardware really made it.
 */
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cstdarg>
#include <ucontext.h>
#include <deque>
#include <map>
#include <vector>
#include <string>
#include <functional>
#include <algorithm>
#include <random>
#include <unistd.h>
#include <sys/wait.h>
#include "proto.h"

typedef uint64_t T;			/* ticks of the counter, 200 for each us */
static T now;
static T end_time;
static const T us = 200, ms = 200000;

static uint32_t reg_get(uint32_t a);
static void reg_set(uint32_t a, uint32_t v);
struct Reg {
	uint32_t a;
	explicit Reg(uint32_t x) : a(x) {}
	operator uint32_t() const { return reg_get(a); }
	Reg &operator=(uint32_t v) { reg_set(a, v); return *this; }
	Reg &operator&=(uint32_t v) { reg_set(a, reg_get(a) & v); return *this; }
};
static uint32_t count(void);
static void sim_yield(void);
#include FW

/* ------------------------------------------------------------------ parameters */
struct Par {
	unsigned pbf = 24576;		/* bytes of packet memory for TX */
	unsigned agg = 12;		/* frames in an aggregate */
	double mbit = 40;
	T gap = 100 * us;		/* backoff, preamble and block ack */
	T result_gap = 0;		/* between the results of an aggregate */
	double p_fail = 0.05;		/* no ACK */
	T result_late = 5 * us;		/* from an empty packet memory to the result */
	bool dead_air = false;		/* nothing can be sent */
	uint32_t pcnt_leak = 0;		/* the counter never gets to 0 */
	double eth_loss = 0, eth_swap = 0, eth_dup = 0;
	/*
	 * As seen on a RT-N65U: for an aggregate the radio looks behind frames of other
	 * stations and other TIDs, and it also takes frames without TXWI_W0_AMPDU.
	 */
	bool pass_over = true;
	unsigned tries = 1;		/* for a frame of an aggregate, see t_retry() */
	/*
	 * The station answers an A-MPDU with a block ack, and the radio stores it like
	 * other frames. On a RT-N65U it was there up to 20 us behind the results.
	 */
	T ba_late = 25 * us;		/* behind the frames, at most */
	double ba_loss = 0;		/* there was no room to store it */
} par;
static std::mt19937 rng(1);
static double rnd() { return std::uniform_real_distribution<>(0, 1)(rng); }
static unsigned rint_(unsigned a, unsigned b) { return a + rng() % (b - a + 1); }

/* ------------------------------------------------------------------- the truth */
struct Frame {
	uint32_t id;			/* index in frames */
	unsigned ring, len, wcid;
	uint16_t seq;
	uint16_t sn;			/* 802.11 sequence number, for each station and TID */
	bool ack, ampdu, bar;
	unsigned tid;			/* 0 or 1, 2: not QoS data */
	int tries;
	bool told_ok;
	unsigned pid;
	T sent;
	bool link_lost;			/* a packet of it did not get to the chip */
	bool out_of_order;		/* its packets were moved or doubled */
	/* what happened */
	int aired;			/* how often it was on the air */
	int hw;				/* -1: no result, 0: failed, 1: ACK */
	bool hw_lost;			/* the result did not fit into the FIFO */
	int told;			/* 0: nothing, 1: unknown, 2: result, 3: skipped */
	T told_at;
	std::vector<uint8_t> data;
};
static std::vector<Frame> frames;
static std::map<uint16_t, uint32_t> label;	/* of a value -> id */
static uint16_t next_label;

static int errors, max_errors = 5;
static bool quiet_errors;
static std::map<std::string, int> err_kind;
static void fail(const char *kind, const char *fmt, ...)
{
	va_list ap;

	errors++;
	err_kind[kind]++;
	if (quiet_errors || errors > max_errors)
		return;
	printf("    WRONG %s: ", kind);
	va_start(ap, fmt);
	vprintf(fmt, ap);
	va_end(ap);
	printf(" [%.3f ms]\n", now / 200000.0);
}

/* ------------------------------------------------------------------- the radio */
static uint32_t ctx[6], dtx[6], base_[6], cnt_[6], rx_base, rx_cnt, rx_crx, rx_drx;
static uint32_t regs[0x400000 / 4];
static uint32_t int_src;
struct InPbf { uint32_t id; unsigned pages; };
static std::deque<InPbf> pbf[4];
static unsigned pbf_pages, ring_pages[4];
struct Hw { uint32_t v; uint32_t id; };
static std::deque<Hw> sta;		/* TX_STA_FIFO */
static std::deque<std::pair<T, Hw>> sta_later;
static std::vector<uint32_t> on_air;
static unsigned air_ring;
static T air_end;
static uint32_t cnt_ok, cnt_fail;	/* TX_STA_CNT1, TX_STA_CNT0 */
static int hw_overflow;			/* results that were lost in this way */
static std::function<bool(const Frame &)> eat_result;	/* loss without a full FIFO */
static std::vector<std::pair<uint32_t, T>> air_log;
/* what each station has received, by station and TID: SN -> true for the last 64 */
struct Window { bool any; uint16_t last; uint64_t map; };	/* bit 63: last */
static std::map<unsigned, Window> window;
struct Ba { T t; unsigned wcid; std::vector<uint8_t> d; };
static std::deque<Ba> ba_later;
static int n_ba_sent, n_ba_lost;
static const uint8_t real_tid[4][2] = { { 0, 3 }, { 2, 1 }, { 4, 5 }, { 6, 7 } };
static T busy_time;			/* of the transmitter */
static T next_beacon = ~0ull;
static std::deque<T> beacons;		/* not told to the host yet */
static T max_beacon_delay;

static uint32_t body_id(uint32_t p0, uint32_t p1, unsigned l1)
{
	/* the ID is in the last 4 bytes of the frame */
	uint32_t v;

	(void)p0;
	memcpy(&v, (void *)(uintptr_t)(p1 + l1 - 4), 4);
	return v;
}

static void dma_run()
{
	for (int q = 3; q >= 0; q--)
		while (cnt_[q] && dtx[q] != ctx[q]) {
			struct desc *d = (struct desc *)(uintptr_t)base_[q] + dtx[q];
			unsigned l0 = d->w2 >> 16 & 0x3fff, l1 = d->w2 & 0x3fff;
			unsigned pages = (l0 + l1 + 127) / 128;

			if (d->w2 & DMA_DONE) {
				fail("dma", "ring %d: descriptor %u is not ready", q, dtx[q]);
				dtx[q] = ctx[q];
				break;
			}
			if ((ring_pages[q] + pages) * 128 > par.pbf && ring_pages[q])
				break;
			uint32_t id = body_id(d->w1, d->w3, l1);
			if (id >= frames.size()) {
				fail("content", "ring %d: garbage", q);
				id = 0;
			} else {
				Frame &f = frames[id];
				std::vector<uint8_t> got((uint8_t *)(uintptr_t)d->w1,
							 (uint8_t *)(uintptr_t)d->w1 + l0);
				got.insert(got.end(), (uint8_t *)(uintptr_t)d->w3,
					   (uint8_t *)(uintptr_t)d->w3 + l1);
				if (got != f.data || f.ring != (unsigned)q)
					fail("content", "frame %u seq %u differs", id, f.seq);
			}
			pbf[q].push_back({ id, pages });
			pbf_pages += pages;
			ring_pages[q] += pages;
			d->w2 = d->w2 | DMA_DONE;
			dtx[q] = (dtx[q] + 1) % cnt_[q];
		}
}

static uint32_t hw_value(const Frame &f, bool ok, bool agg, unsigned pid)
{
	uint32_t v = 1 | pid << 1 | (ok ? 0x20 : 0) | (agg ? 0x40 : 0) | (f.ack ? 0x80 : 0) |
		     f.wcid << 8 | (uint32_t)next_label << 16;

	label[next_label++] = f.id;
	return v;
}

static void pbf_remove(uint32_t id)
{
	auto &l = pbf[air_ring];

	for (auto i = l.begin(); i != l.end(); i++)
		if (i->id == id) {
			pbf_pages -= i->pages;
			ring_pages[air_ring] -= i->pages;
			l.erase(i);
			return;
		}
}

static void received(const Frame &f)
{
	Window &w = window[f.wcid << 4 | real_tid[f.ring][f.tid]];
	unsigned d = (f.sn - w.last) & 0xfff;

	if (!w.any) {
		w.any = true;
		w.last = f.sn;
		w.map = 1ull << 63;
	} else if (d && d < 2048) {
		w.map = (d < 64 ? w.map >> d : 0) | 1ull << 63;
		w.last = f.sn;
	} else if (4096 - d < 64) {
		w.map |= 1ull << (63 - (4096 - d) % 4096);
	}
}
static void send_ba(const Frame &f)
{
	unsigned tid = real_tid[f.ring][f.tid];
	Window &w = window[f.wcid << 4 | tid];
	uint16_t ctl = tid << 12 | 4, ssc = ((w.last - 63) & 0xfff) << 4;
	Ba b = { now + (T)(rnd() * par.ba_late), f.wcid, std::vector<uint8_t>(28, 0) };

	b.d[0] = 0x94;
	memcpy(&b.d[16], &ctl, 2);
	memcpy(&b.d[18], &ssc, 2);
	memcpy(&b.d[20], &w.map, 8);
	n_ba_sent++;
	if (rnd() < par.ba_loss)
		n_ba_lost++;
	else
		ba_later.push_back(b);
}

static void air_done()
{
	/* also with a single frame, if it may be part of an aggregate */
	bool agg = frames[on_air[0]].ampdu, any = false;
	unsigned pid = frames[on_air[0]].pid;
	T t = now + par.result_late;

	for (uint32_t id : on_air) {
		Frame &f = frames[id];
		bool ok = !f.ack || rnd() >= par.p_fail;

		if (ok && f.ack && f.tid < 2) {
			received(f);
			any = true;
		}
		if (!ok && (unsigned)++f.tries < par.tries)
			continue;		/* again in the next aggregate */
		f.aired++;
		f.hw = ok;
		(ok ? cnt_ok : cnt_fail)++;
		air_log.push_back({ id, now });
		if (!eat_result || !eat_result(f))
			sta_later.push_back({ t, { hw_value(f, ok, agg, pid), id } });
		else
			f.hw_lost = true;
		t += par.result_gap;
		pbf_remove(id);
	}
	if (agg && any)
		send_ba(frames[on_air[0]]);
	on_air.clear();
}

/* ------------------------------------------------------------ the Ethernet link */
struct Pkt { T t; std::vector<uint8_t> d; };
static std::deque<Pkt> to_chip;
static uint32_t etx_base, etx_cnt, etx_ctx, etx_dtx, erx_base, erx_cnt, erx_calc, erx_drx;
static bool eth_tx_stuck;
static void host_rx(const std::vector<uint8_t> &d);
static std::function<void()> host_poll;
static T next_poll;
static int rx_overrun;

static void eth_run()
{
	while (!eth_tx_stuck && etx_cnt && etx_dtx != etx_ctx) {
		struct desc *d = (struct desc *)(uintptr_t)etx_base + etx_dtx;
		unsigned l0 = d->w2 >> 16 & 0x3fff, l1 = d->w2 & 0x3fff;
		std::vector<uint8_t> p((uint8_t *)(uintptr_t)d->w1,
				       (uint8_t *)(uintptr_t)d->w1 + l0);

		if (d->w3)
			p.insert(p.end(), (uint8_t *)(uintptr_t)d->w3,
				 (uint8_t *)(uintptr_t)d->w3 + l1);
		d->w2 = d->w2 | DMA_DONE;
		etx_dtx = (etx_dtx + 1) % etx_cnt;
		host_rx(p);
	}
	while (erx_cnt && !to_chip.empty() && to_chip.front().t <= now) {
		struct desc *d = (struct desc *)(uintptr_t)erx_base + erx_drx;

		if (d->w2 & DMA_DONE)
			break;			/* flow control: it waits in the switch */
		std::vector<uint8_t> &p = to_chip.front().d;
		memcpy((void *)(uintptr_t)d->w1, p.data(), p.size());
		d->w2 = DMA_DONE | (uint32_t)p.size() << 16;
		erx_drx = (erx_drx + 1) % erx_cnt;
		to_chip.pop_front();
	}
}

static bool air_rx(const std::vector<uint8_t> &frame, unsigned wcid = 0, uint32_t info = 0);
static bool in_sim;
static T last_run;
static void advance(T dt)
{
	now += dt;
	if (in_sim || now - last_run < us / 2)
		return;
	in_sim = true;
	last_run = now;
	if (now >= next_beacon) {
		int_src |= INT_TBTT;
		beacons.push_back(now);
		next_beacon += 102400 * us;
	}
	while (!sta_later.empty() && sta_later.front().first <= now) {
		Hw h = sta_later.front().second;

		sta_later.pop_front();
		if (sta.size() < 16) {
			sta.push_back(h);
		} else {
			hw_overflow++;
			frames[h.id].hw_lost = true;
		}
	}
	while (!ba_later.empty() && ba_later.front().t <= now) {
		if (!air_rx(ba_later.front().d, ba_later.front().wcid, 0x10))
			n_ba_lost++;
		ba_later.pop_front();
	}
	if (!on_air.empty() && now >= air_end)
		air_done();
	dma_run();
	if (on_air.empty() && !par.dead_air) {
		for (int k = 0, q = rng() % 4; k < 4; k++, q = (q + 1) % 4) {
			if (pbf[q].empty())
				continue;
			unsigned bytes = 0, n = 0;
			Frame &h = frames[pbf[q][0].id];

			for (auto &e : pbf[q]) {
				Frame &f = frames[e.id];
				if (n && (!h.ampdu || n >= par.agg))
					break;
				if (n && (f.wcid != h.wcid || f.tid != h.tid || f.tid > 1 ||
					  !f.ack || (!f.ampdu && !par.pass_over))) {
					if (par.pass_over)
						continue;
					break;
				}
				/* a block ack has room for 64 */
				if (n && ((f.sn - h.sn) & 0xfff) >= 64)
					break;
				on_air.push_back(e.id);
				bytes += f.len;
				n++;
			}
			air_ring = q;
			air_end = now + par.gap + (T)(bytes * 8 / par.mbit * us);
			busy_time += air_end - now;
			break;
		}
	}
	eth_run();
	if (host_poll && now >= next_poll) {
		next_poll = now + 20 * us;
		host_poll();
	}
	in_sim = false;
}

static uint32_t count(void)
{
	advance(10);				/* 50 ns */
	return (uint32_t)now;
}

static uint32_t reg_get(uint32_t a)
{
	if (a < 0x10000000)
		return *(uint32_t *)(uintptr_t)a;
	advance(30);				/* 150 ns */
	if (a == TX_STA_FIFO) {
		if (sta.empty())
			return 0;
		uint32_t v = sta.front().v;
		sta.pop_front();
		return v;
	}
	if (a == WMAC + 0x1710 || a == WMAC + 0x170c) {
		uint32_t &c = a == WMAC + 0x1710 ? cnt_ok : cnt_fail, v = c;
		c = 0;
		return v;
	}
	if (a == TXRXQ_PCNT)
		return std::min(pbf_pages, 255u) << 16 | par.pcnt_leak;
	if (a == INT_SOURCE_CSR)
		return int_src;
	for (unsigned q = 0; q < 4; q++)
		if (a == WLAN_TX_DTX(q))
			return dtx[q];
	if (a >= 0x10000000 && a < 0x10400000)
		return regs[(a - 0x10000000) / 4];
	return 0;
}

static void reg_set(uint32_t a, uint32_t v)
{
	if (a < 0x10000000) {
		*(uint32_t *)(uintptr_t)a = v;
		return;
	}
	advance(10);
	for (unsigned q = 0; q < 6; q++) {
		if (a == WLAN_TX_BASE(q)) base_[q] = v;
		if (a == WLAN_TX_CNT(q)) cnt_[q] = v;
		if (a == WLAN_TX_CTX(q)) ctx[q] = v;
		if (a == WLAN_TX_DTX(q)) dtx[q] = v;
	}
	if (a == INT_SOURCE_CSR) int_src &= ~v;
	else if (a == TX_BASE_PTR0) etx_base = v;
	else if (a == TX_MAX_CNT0) etx_cnt = v;
	else if (a == TX_CTX_IDX0) etx_ctx = v;
	else if (a == RX_BASE_PTR0) erx_base = v;
	else if (a == RX_MAX_CNT0) erx_cnt = v;
	else if (a == RX_CALC_IDX0) erx_calc = v;
	else if (a == WLAN_RX_BASE) rx_base = v, rx_drx = 0;
	else if (a == WLAN_RX_CNT) rx_cnt = v;
	else if (a == WLAN_RX_CRX) rx_crx = v;
	else if (a >= 0x10000000 && a < 0x10400000)
		regs[(a - 0x10000000) / 4] = v;
}

/* a frame from the air */
static bool air_rx(const std::vector<uint8_t> &frame, unsigned wcid, uint32_t info)
{
	struct desc *d = (struct desc *)(uintptr_t)rx_base + rx_drx;
	uint32_t wi[4] = { (uint32_t)frame.size() << 16 | wcid, 0, 0, 0 };

	if (!rx_cnt || d->w2 & DMA_DONE)
		return false;
	memcpy((void *)(uintptr_t)d->w1, wi, 16);
	memcpy((void *)(uintptr_t)(d->w1 + 16), frame.data(), frame.size());
	d->w4 = info;
	d->w2 = DMA_DONE;
	rx_drx = (rx_drx + 1) % rx_cnt;
	return true;
}

/* -------------------------------------------------------------------- the host */
#define NQ 4
struct HostRing {
	uint16_t next = 0, tail = 0;	/* seq of the next frame, of the first without a result */
	std::deque<uint32_t> q;		/* ids that wait */
	unsigned idx = 0;
	uint32_t start_seq[8], start_key[8];
	bool start_ok[8] = {};
} hr[NQ];
static const uint8_t chip_mac[6] = { 2, 1, 2, 3, 4, 5 }, host_mac[6] = { 2, 9, 8, 7, 6, 5 };
static int n_status, n_valid, n_unknown, n_skipped, n_stale, n_ba, n_rx;
static uint32_t no_start_seen;
static uint32_t ops_answer[366];
static bool ops_done;
static uint16_t ops_seq;
static std::vector<std::pair<uint32_t, uint32_t>> log_;	/* raw results, seq */
static bool keep_log;
static T link_delay = 20 * us;

static void push_packet(const std::vector<uint8_t> &d, bool may_fail, Frame *f)
{
	if (may_fail && rnd() < par.eth_loss) {
		if (f)
			f->link_lost = true;
		return;
	}
	Pkt p = { now + link_delay, d };
	if (may_fail && rnd() < par.eth_swap && to_chip.size() > 2) {
		/* it overtakes some others */
		unsigned k = rint_(1, std::min<size_t>(to_chip.size() - 1, 6));
		p.t = to_chip[to_chip.size() - k].t;
		to_chip.insert(to_chip.end() - k, p);
		if (f)
			f->out_of_order = true;
		return;
	}
	to_chip.push_back(p);
	if (may_fail && rnd() < par.eth_dup) {
		to_chip.push_back(p);
		if (f)
			f->out_of_order = true;
	}
}

static std::vector<uint8_t> packet(uint8_t type, uint16_t seq, uint16_t a, uint16_t b,
				   const uint8_t *d, unsigned len)
{
	std::vector<uint8_t> p(24 + len);
	uint16_t w[4] = { seq, (uint16_t)len, a, b };

	memcpy(&p[0], chip_mac, 6);
	memcpy(&p[6], host_mac, 6);
	p[12] = 0x88, p[13] = 0xb5, p[14] = INIC_VERSION, p[15] = type;
	memcpy(&p[16], w, 8);
	if (len)
		memcpy(&p[24], d, len);
	if (p.size() < 60)
		p.resize(60);
	return p;
}

static void send_ops(const std::vector<uint32_t> &w, unsigned n, bool fresh = false)
{
	ops_done = false;
	push_packet(packet(T_OPS, ++ops_seq, n, fresh ? OPS_FRESH : 0,
			   (const uint8_t *)w.data(), w.size() * 4), false, nullptr);
}

struct Opt {
	unsigned wcid = 1;
	bool ack = true, ampdu = true, bar = false;
	bool no_short = false;
	unsigned tid = 0;
	unsigned first = 1480;		/* bytes in the first packet if there are two */
	bool lose = false, manual = false;	/* manual: do not send, only make it */
};

/* what the driver does for a frame; returns its id */
static uint32_t host_send(unsigned ring, unsigned len, Opt o = Opt())
{
	static std::map<unsigned, uint16_t> next_sn;
	HostRing &h = hr[ring];
	Frame f = {};
	uint32_t w[4], hdr[8];

	len = std::max(len, 72u);
	f.id = frames.size();
	f.ring = ring, f.len = len, f.wcid = o.wcid, f.seq = h.next++;
	/* rate control samples are not marked for an aggregate */
	f.ack = o.ack, f.ampdu = o.ampdu && f.id % 50 != 49, f.bar = o.bar;
	f.tid = o.bar || !o.ack ? 2 : o.tid;
	f.sn = next_sn[f.tid < 2 ? o.wcid << 4 | real_tid[ring][f.tid] : 0xfff]++ & 0xfff;
	f.pid = (h.idx++ % 126 % 3 + 1) << 2 | ring;
#ifdef PID_IS_TID
	f.pid = (f.tid + 1) << 2 | ring;
#endif
	f.sent = now, f.hw = -1;
	f.data.resize(len);
	for (unsigned i = 0; i < len; i++)
		f.data[i] = 0x55 ^ i ^ f.id;
	w[0] = f.ampdu ? 0x10 : 0;
	w[1] = o.ack | o.wcid << 8 | (len - 16) << 16 | f.pid << 28;
	w[2] = w[3] = 0;
	memcpy(&f.data[0], w, 16);
	memset(hdr, 0, sizeof(hdr));
	hdr[0] = o.bar ? FC_BAR : FC_QOS | 0x200;
	hdr[1] = 0x01010100 + o.wcid;
	hdr[2] = 0x02020202 + o.wcid;
	hdr[5] = 0x0303 | (uint32_t)(f.sn << 4) << 16;	/* sequence control */
	hdr[6] = f.tid < 2 ? real_tid[ring][f.tid] : 0;
	memcpy(&f.data[16], hdr, 32);
	memset(&f.data[48], 0xaa, 4);
	memcpy(&f.data[len - 4], &f.id, 4);
	h.q.push_back(f.id);
	frames.push_back(f);

	Frame &r = frames.back();
	uint16_t a = ring | TX_WIV;
	const unsigned n = 52;			/* TXWI, QoS header with pad, LLC */
	unsigned slot = (o.wcid * 2 + o.ampdu) % 8;

	if (o.manual)
		return r.id;
	if (!o.bar && !o.no_short && (!o.ampdu || f.id % 50 != 49)) {
		unsigned key = o.wcid | o.ampdu << 8 | o.ack << 9 | f.tid << 10;

		if (h.start_ok[slot] && h.start_key[slot] == key && !o.lose) {
			std::vector<uint8_t> d(8 + len - n);

			memcpy(&d[0], &r.data[4], 4);
			memcpy(&d[4], &r.data[38], 2);
			memcpy(&d[8], &r.data[n], len - n);
			if (d.size() + INIC_HDR <= INIC_MTU) {
				push_packet(packet(T_TX_SHORT, r.seq, a | slot << TX_SLOT_SHIFT |
						   (n - 44) / 4 << TX_START_SHIFT,
						   h.start_seq[slot], &d[0], d.size()), true, &r);
				return r.id;
			}
		} else {
			a |= TX_SAVE | slot << TX_SLOT_SHIFT;
			h.start_ok[slot] = true;
			h.start_seq[slot] = r.seq;
			h.start_key[slot] = key;
		}
	}
	if (o.lose) {
		r.link_lost = true;
		return r.id;
	}
	if (len <= 1490) {
		push_packet(packet(T_TX, r.seq, a, len, &r.data[0], len), true, &r);
		return r.id;
	}
	push_packet(packet(T_TX, r.seq, a, len, &r.data[0], o.first), true, &r);
	push_packet(packet(T_TX, r.seq, a | TX_SECOND, len, &r.data[o.first], len - o.first),
		    true, &r);
	return r.id;
}
static void head(uint32_t id, unsigned n = 1480, unsigned total = 0)
{
	Frame &f = frames[id];
	push_packet(packet(T_TX, f.seq, f.ring | TX_WIV, total ? total : f.len, &f.data[0], n),
		    false, &f);
}
static void tail(uint32_t id, unsigned n = 1480, unsigned total = 0)
{
	Frame &f = frames[id];
	push_packet(packet(T_TX, f.seq, f.ring | TX_WIV | TX_SECOND, total ? total : f.len,
			   &f.data[n], f.len - n), false, &f);
}
static void whole(uint32_t id)
{
	Frame &f = frames[id];
	push_packet(packet(T_TX, f.seq, f.ring | TX_WIV, f.len, &f.data[0], f.len), false, &f);
}

static void told(uint32_t id, int what)
{
	Frame &f = frames[id];

	f.told = what;
	f.told_at = now;
	if (what == 1) {
		n_unknown++;
	} else if (what == 3) {
		n_skipped++;
	}
	if (what != 2)
		for (unsigned i = 0; i < 8; i++)	/* rt2800eth_forget_start() */
			if (hr[f.ring].start_seq[i] == f.seq)
				hr[f.ring].start_ok[i] = false;
}

static uint16_t last_seq[4];
static bool have_last[4];
static T host_timeout = 2000 * ms;
static T last_result[4];
static int n_timeout;

static void host_rx(const std::vector<uint8_t> &d)
{
	uint16_t w[4];
	uint32_t v[2 + 2 * MAX_STATUS];

	if (d[15] == T_RX || d[15] == T_RX_SHORT) {
		n_rx++;
		if (d[15] == T_RX && d.size() > 24 + 8 + 16 && d[24 + 8 - 2 + 16] == 0x94)
			n_ba++;
		return;
	}
	memcpy(w, &d[16], 8);
	if (d[15] == T_OPS_REPLY) {
		if (w[0] == ops_seq) {
			ops_done = true;
			memcpy(ops_answer, &d[24], w[1]);
		}
		return;
	}
	if (d[15] != T_STATUS)
		return;
	n_status++;
	if (w[2] > MAX_STATUS || w[1] != 8 + 8 * w[2] || d.size() < 24u + w[1]) {
		fail("format", "status with %u results, %u bytes", w[2], w[1]);
		return;
	}
	memcpy(v, &d[24], w[1]);
	if (v[0] & INT_TBTT)
		while (!beacons.empty()) {
			max_beacon_delay = std::max(max_beacon_delay, now - beacons.front());
			beacons.pop_front();
		}
	no_start_seen |= v[1];
	for (int i = 0; i < 32; i++)
		if (v[1] >> i & 1)
			hr[i / 8].start_ok[i % 8] = false;
	for (unsigned i = 0; i < w[2]; i++) {
		uint32_t val = v[2 + 2 * i];
		uint16_t seq = v[3 + 2 * i];
		unsigned ring = val >> 1 & 3;
		HostRing &h = hr[ring];

		if (keep_log)
			log_.push_back({ val, seq | ring << 16 });
		/* the protocol: in the order of the frames, at most one for each */
		if (have_last[ring] && (int16_t)(seq - last_seq[ring]) <= 0)
			fail("order", "ring %u: result for %u after %u", ring, seq, last_seq[ring]);
		have_last[ring] = true;
		last_seq[ring] = seq;
		if (val & 1) {
			n_valid++;
			uint32_t id = label.at(val >> 16);
			if (frames[id].ring != ring || frames[id].seq != seq)
				fail("attribution", "ring %u: result of %u told for %u", ring,
				     frames[id].seq, seq);
			if (frames[id].ring == ring && (int16_t)(seq - h.tail) >= 0 &&
			    (int16_t)(h.next - seq) > 0) {
				Frame &f = frames[h.q[(uint16_t)(seq - h.tail)]];

				f.told_ok = val & 0x20;	/* check_end() compares it */
				if (f.wcid != frames[id].wcid || f.tid != frames[id].tid)
					fail("stream", "ring %u: result of %u for station %u, TID %u "
					     "told for %u for station %u, TID %u", ring, frames[id].seq,
					     frames[id].wcid, frames[id].tid, seq, f.wcid, f.tid);
			}
		}
		if ((int16_t)(seq - h.tail) < 0 || (int16_t)(h.next - seq) <= 0) {
			n_stale++;
			continue;
		}
		while (h.tail != seq) {
			told(h.q.front(), 3);
			h.q.pop_front();
			h.tail++;
		}
		told(h.q.front(), val & 1 ? 2 : 1);
		h.q.pop_front();
		h.tail++;
		last_result[ring] = now;
	}
}

/* rt2800eth_txdone() */
static void host_timeouts()
{
	for (int r = 0; r < 4; r++)
		while (!hr[r].q.empty() && now - frames[hr[r].q.front()].sent > host_timeout &&
		       now - last_result[r] > host_timeout) {
			n_timeout++;
			told(hr[r].q.front(), 3);
			hr[r].q.pop_front();
			hr[r].tail++;
		}
}

/* ----------------------------------------------------------------- to run tests */
static ucontext_t c_test, c_fw;

/* called at the start of each round of the main loop */
static void sim_yield(void)
{
	if (now >= end_time)
		swapcontext(&c_fw, &c_test);
}

static void fw_entry() { fw_main(0, 0); }

/* let the firmware run for this time, up to the end of a round of its main loop */
static void run(T dt)
{
	static char stack[1 << 20];
	static bool started;

	if (!started) {
		started = true;
		getcontext(&c_fw);
		c_fw.uc_stack.ss_sp = stack;
		c_fw.uc_stack.ss_size = sizeof(stack);
		makecontext(&c_fw, fw_entry, 0);
	}
	end_time = now + dt;
	swapcontext(&c_test, &c_fw);
}

static uint32_t fw_stat(int i) { return stats[i]; }
static bool wait_ops(T t = 50 * ms)
{
	for (T i = 0; i < t && !ops_done; i += 100 * us)
		run(100 * us);
	return ops_done;
}
static void write_reg(uint32_t a, uint32_t v)
{
	send_ops({ a | OP_WRITE, v }, 1);
	if (!wait_ops())
		fail("ops", "no answer");
}
static uint32_t read_reg(uint32_t a)
{
	send_ops({ a | OP_READ, 0 }, 1);
	if (!wait_ops())
		fail("ops", "no answer");
	return ops_answer[0];
}
static void radio_reset()
{
	for (int q = 0; q < 4; q++) {
		pbf[q].clear();
		ring_pages[q] = 0;
		hr[q] = HostRing();
		have_last[q] = false;
	}
	pbf_pages = 0;
	on_air.clear();
	sta.clear();
	sta_later.clear();
	ba_later.clear();
	window.clear();
	int_src = 0;
	beacons.clear();
}
static void boot()
{
	run(1 * ms);
	send_ops({ FW_STATS | OP_READ, 0 }, 1, true);
	wait_ops();
	radio_reset();
	write_reg(FW_CTRL, FW_RUN | FW_LARGE);
	if (read_reg(FW_CTRL) != (FW_RUN | FW_LARGE))
		fail("ops", "rings do not run");
}
static unsigned waiting()
{
	unsigned n = 0;

	for (auto &h : hr)
		n += h.q.size();
	return n;
}
static void leaks()
{
	unsigned held = 0, parts = 0;

	for (int q = 0; q < 4; q++) {
		held += (ring[q].put - ring[q].get) % WNTX;
		parts += ring[q].part != NONE;
	}
	if (nefree + held + parts != EBUFS - NRX)
		fail("leak", "%u of %u Ethernet buffers", nefree + held + parts, EBUFS - NRX);
	tx_reclaim();
	unsigned w = 0;
	for (unsigned i = 0; i < NTX; i++)
		w += tx_buf[i] != NONE;
	for (unsigned i = 0; i < WNRX; i++)
		w += wrx_buf[i] != NONE;
	if (nwfree + w != WBUFS)
		fail("leak", "%u of %u radio buffers", nwfree + w, WBUFS);
}
static int end_ok, end_loss;	/* lost frames told as sent, and the other way round */
/* everything that must be true when all is quiet; frames from the index on */
static void check_end(size_t from = 0, bool strict = true)
{
	std::map<unsigned, uint32_t> last;	/* of the frames that stay in order */

	for (size_t i = from; i < frames.size(); i++) {
		Frame &f = frames[i];

		if (!f.told)
			fail("no result", "ring %u seq %u", f.ring, f.seq);
		if (strict && !f.link_lost && !f.out_of_order && f.aired != 1)
			fail("sent", "ring %u seq %u was %d times on the air", f.ring, f.seq,
			     f.aired);
		/* now that all is over: what the host was told has to be what happened */
		if (f.told == 2 && f.hw >= 0 && f.told_ok != (f.hw == 1)) {
			(f.told_ok ? end_ok : end_loss)++;
			fail("outcome", "ring %u seq %u: told %s, but it was %s", f.ring, f.seq,
			     f.told_ok ? "sent" : "lost", f.hw ? "sent" : "lost");
		}
		if (f.aired > 1)
			fail("sent", "ring %u seq %u was %d times on the air", f.ring, f.seq,
			     f.aired);
	}
	for (auto &e : air_log) {
		Frame &f = frames[e.first];

		if (e.first < from || f.out_of_order)
			continue;
		unsigned k = f.ring | f.tid << 2 | f.wcid << 4 | f.ack << 12;
		if (last.count(k) && par.eth_swap == 0 && par.tries == 1 && e.first < last[k])
			fail("air order", "ring %u: %u after %u", f.ring, e.first, last[k]);
		last[k] = e.first;
	}
	leaks();
}
#include "tests.inc"
