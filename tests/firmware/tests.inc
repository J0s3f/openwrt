/* one process for each test, so that all of them start with a fresh chip */
static void note(const char *fmt, ...)
{
	va_list ap;

	printf("    ");
	va_start(ap, fmt);
	vprintf(fmt, ap);
	va_end(ap);
	printf("\n");
}
#define CHECK(x) do { if (!(x)) fail("check", "%s (line %d)", #x, __LINE__); } while (0)
static bool is(uint32_t id, int what) { return frames[id].told == what; }
static bool unknown(uint32_t id) { return is(id, 1) || is(id, 3); }

#ifdef NEWFW
static uint32_t peek_doubt() { return doubt; }
static bool peek_pause() { return paused; }
static unsigned pauses() { return stats[S_PAUSE]; }
#else
static uint32_t peek_doubt() { return 0; }
static bool peek_pause() { return false; }
static unsigned pauses() { return 0; }
#endif
static T doubt_since, doubt_max;	/* how long the accounting was not certain */
static int doubt_n;
static void watch(T dt)
{
	for (T i = 0; i < dt; i += 20 * us) {
		run(20 * us);
		if (peek_doubt() && !doubt_since) {
			doubt_since = now;
			doubt_n++;
		} else if (!peek_doubt() && doubt_since) {
			doubt_max = std::max(doubt_max, now - doubt_since);
			doubt_since = 0;
		}
	}
}
static void counters()
{
	note("sent %zu: result %d, unknown %d, left out %d; FIFO overflows %d", frames.size(),
	     n_valid, n_unknown, n_skipped, hw_overflow);
#ifdef NEWFW
	note("firmware: STAFULL %u STALOST %u STALATE %u NOMATCH %u OLD %u PAUSE %u PAUSEMAX %.1f ms "
	     "PROOF %u", stats[S_STAFULL], stats[S_STALOST], stats[S_STALATE], stats[S_NOMATCH],
	     stats[S_OLD], stats[S_PAUSE], stats[S_PAUSEMAX] / 200000.0, stats[S_PROOF]);
#ifdef HAS_MISFIT
	note("block acks: %d, %d not stored; %u results without a frame that fits", n_ba_sent, n_ba_lost,
	     stats[S_MISFIT]);
#endif
#ifdef PATCHED
	note("test patch: %u values, hardware counted %u with and %u without success",
	     stats[S_VALUES], stats[S_HWOK], stats[S_HWFAIL]);
#endif
#else
	note("firmware: STAFULL %u STALOST %u STALATE %u", stats[S_STAFULL], stats[S_STALOST],
	     stats[S_STALATE]);
#endif
}
static bool more_to_send();
static void quiet(T t = 5000 * ms)
{
	T end = now + t;

	while (now < end && (waiting() || more_to_send()))
		watch(1 * ms);
	watch(5 * ms);
}
/* keep at least n frames of this kind on their way */
struct Load { unsigned ring, n, min, max; Opt o; unsigned left; };
static std::vector<Load> loads;
static bool more_to_send()
{
	for (Load &l : loads)
		if (l.left && l.left < 1u << 20)
			return true;
	return false;
}
static void feed()
{
	for (Load &l : loads)
		while (l.left && hr[l.ring].q.size() < l.n) {
			l.left--;
			host_send(l.ring, rint_(l.min, l.max), l.o);
		}
}

/* ---------------------------------------------------- the table of finding R1 */
static void t_row1()
{
	uint32_t a = host_send(0, 200);

	eat_result = [=](const Frame &f) { return f.id == a; };
	run(10 * ms);
	CHECK(unknown(a));
	note("42: unknown after %.1f ms", (frames[a].told_at - frames[a].sent) / 200000.0);
	uint32_t b = host_send(0, 200);
	run(10 * ms);
	CHECK(is(b, 2));
	check_end();
}
static void t_row2_single()
{
	/* 18 single frames while the main loop stands still: 16 results fit */
	Opt o;

	o.ampdu = false;
	par.agg = 1;
	par.mbit = 130;
	par.dead_air = true;
	uint32_t a = frames.size();
	for (int i = 0; i < 18; i++)
		host_send(0, 200, o);
	run(1 * ms);
	send_ops({ 0x10180000 | OP_POLL, 1, 1, 20000 }, 1);
	par.dead_air = false;
	run(40 * ms);
	CHECK(hw_overflow == 2 && frames[a + 17].hw_lost);
	CHECK(unknown(a + 16) && unknown(a + 17));
	uint32_t c = host_send(0, 200, o);
	run(10 * ms);
	CHECK(is(c, 2));
	check_end();
	counters();
}
static void t_row2_full()
{
	/* 18 frames in one aggregate: 16 results fit. The result of "20" is gone, the
	 * one of "21" comes later. All are aggregates for one station. */
	par.agg = 17;
	par.p_fail = 0;
	par.dead_air = true;
	uint32_t a = 0, b;
	for (int i = 0; i < 17; i++)
		a = host_send(0, 200);		/* the last one is "20" */
	b = host_send(0, 200);
	host_send(0, 200);
	run(1 * ms);
	par.dead_air = false;
	run(20 * ms);
	CHECK(hw_overflow == 1 && frames[a].hw_lost);
	CHECK(!is(a, 2));
	CHECK(waiting() == 0);
	note("\"20\": %s, \"21\": %s", unknown(a) ? "unknown" : "result",
	     unknown(b) ? "unknown" : "result");
	uint32_t c = host_send(0, 200);
	run(10 * ms);
	CHECK(is(c, 2));
	check_end();
	counters();
}
static void row34(bool ampdu)
{
	Opt o;

	o.ampdu = ampdu;
	loads.push_back({ 1, 30, 1000, 1500, Opt(), 1u << 30 });
	loads[0].o.wcid = 2;
	host_poll = feed;
	watch(20 * ms);
	std::vector<uint32_t> id;
	id.push_back(host_send(0, 200, o));
	uint32_t a = id[0];
	eat_result = [=](const Frame &f) { return f.id == a; };
	for (int i = 0; i < 4; i++) {
		watch(2300 * ms);
		id.push_back(host_send(0, 200, o));
	}
	watch(100 * ms);
	CHECK(!is(id[0], 2));
	for (int i = 1; i < 5; i++)
		CHECK(is(id[i], 2));
	note("30: no result after %.1f ms, 31 to 34: %s, ring 1 always busy",
	     (frames[a].told_at - frames[a].sent) / 200000.0,
	     is(id[1], 2) && is(id[2], 2) && is(id[3], 2) && is(id[4], 2) ? "their own results" :
	     "not all have their own results");
	/* last row: ring 1 gets empty */
	loads[0].left = 0;
	quiet();
	CHECK(!waiting());
	check_end();
	counters();
}
static void t_row34_single() { row34(false); }
static void t_row34_agg() { row34(true); }

/* -------------------------------------------- losses with a real FIFO overflow */
static void t_burst()
{
	par.agg = 32;
	loads.push_back({ 0, 120, 80, 120, Opt(), 6000 });
	host_poll = feed;
	quiet();
	CHECK(hw_overflow > 100);
	CHECK(!waiting());
	check_end();
	counters();
	note("doubt %d times, up to %.2f ms; %.1f%% of the time on the air", doubt_n,
	     doubt_max / 200000.0, busy_time * 100.0 / now);
}
static void burst_other(unsigned n, unsigned len, double mbit)
{
	/* ring 1 is loaded all the time, one long aggregate each 200 ms in ring 0 */
	par.mbit = mbit;
	loads.push_back({ 1, n, len, len, Opt(), 1u << 30 });
	loads[0].o.wcid = 2;
	host_poll = feed;
	watch(20 * ms);
	T worst = 0;
	for (int i = 0; i < 10; i++) {
		par.agg = 12;
		size_t from = frames.size();
		std::vector<uint32_t> ids;

		par.dead_air = true;
		for (int k = 0; k < 25; k++)
			ids.push_back(host_send(0, 100));
		run(1 * ms);
		par.agg = 25;
		par.dead_air = false;
		T t = now;
		int before = hw_overflow;
		while (now - t < 200 * ms) {
			watch(100 * us);
			bool all = true;
			for (uint32_t id : ids)
				all &= frames[id].told != 0;
			if (all)
				break;
		}
		par.agg = 12;
		for (uint32_t id : ids)
			CHECK(frames[id].told);
		if (hw_overflow > before)
			worst = std::max(worst, now - t);
		/* now the results of ring 0 have to be right again */
		uint32_t id = host_send(0, 100);
		watch(150 * ms);
		CHECK(is(id, 2));
		(void)from;
	}
	CHECK(hw_overflow > 20);
	loads[0].left = 0;
	quiet();
	check_end();
	counters();
	note("doubt %d times, up to %.2f ms; all 25 frames told after %.2f ms at most", doubt_n,
	     doubt_max / 200000.0, worst / 200000.0);
}
static void t_other() { burst_other(30, 1500, 40); }
static void t_other_full() { burst_other(126, 1500, 40); }
static void t_stall()
{
	/* the main loop stands still in a poll operation, as during a calibration */
	loads.push_back({ 0, 100, 300, 1500, Opt(), 1u << 30 });
	loads.push_back({ 2, 60, 300, 1500, Opt(), 1u << 30 });
	loads[1].o.wcid = 2;
	host_poll = feed;
	for (int i = 0; i < 20; i++) {
		watch(100 * ms);
		send_ops({ 0x10180000 | OP_POLL, 1, 1, 5000 }, 1);
	}
	loads[0].left = loads[1].left = 0;
	quiet();
	CHECK(hw_overflow > 50);
	CHECK(!waiting());
	check_end();
	counters();
	note("doubt %d times, up to %.2f ms", doubt_n, doubt_max / 200000.0);
}
static void t_single_loss()
{
	/*
	 * The limit of the method, see t_limit(): results of single frames vanish without
	 * a full FIFO. The packet ID is the same for all of them, so it does not tell. The
	 * results behind it are at the wrong frame until the next proof.
	 */
	static T lost_at, worst;
	Opt o;

	quiet_errors = true;
	o.ampdu = false;
	loads.push_back({ 0, 40, 100, 1500, o, 3000 });
	loads.push_back({ 1, 40, 100, 1500, Opt(), 3000 });
	loads[1].o.wcid = 2;
	host_poll = feed;
	eat_result = [](const Frame &f) {
		if (f.ring || f.seq % 1000 != 50)
			return false;
		lost_at = now;
		return true;
	};
	for (int i = 0, n = 0; i < 50000 && (waiting() || more_to_send()); i++) {
		watch(100 * us);
		if (err_kind["attribution"] != n)
			worst = std::max(worst, now - lost_at);
		n = err_kind["attribution"];
	}
	quiet();
	CHECK(!waiting() && worst < 200 * ms);
	note("3 results vanished: %d at a wrong frame, for %.0f ms at most", err_kind["attribution"],
	     worst / 200000.0);
	check_end();
	note("at the end %d lost frames were told as sent, %d sent frames as lost", end_ok, end_loss);
	errors -= err_kind["attribution"] + err_kind["outcome"];
	counters();
}

/* ------------------------------------------------------ nothing may go wrong here */
static void t_normal()
{
	for (int q = 0; q < 4; q++) {
		loads.push_back({ (unsigned)q, 126, 60, 1532, Opt(), 1u << 30 });
		loads[q].o.wcid = 1 + q % 3;
		loads[q].o.ampdu = q != 3;
	}
	host_poll = feed;
	next_beacon = now + 1000 * us;
	for (int i = 0; i < 60; i++) {
		par.agg = rint_(1, 15);
		par.mbit = rint_(2, 130);
		par.p_fail = rnd() / 3;
		watch(50 * ms);
		/* other people on the channel, as measured: up to 527 ms */
		if (i % 20 == 19) {
			par.dead_air = true;
			watch(527 * ms);
			par.dead_air = false;
		}
	}
	for (Load &l : loads)
		l.left = 0;
	quiet();
	CHECK(!waiting() && !n_unknown && !n_skipped && !pauses());
#ifdef NEWFW
	CHECK(!stats[S_NOMATCH] && !stats[S_OLD] && stats[S_PROOF] > 40);
#endif
	CHECK(!stats[S_STALOST] && !stats[S_STALATE] && !stats[S_TXDROP]);
	check_end();
	counters();
}

static void t_cost()
{
	/* the air time and the frames in 2 s of full load without any trouble */
	par.p_fail = 0;
	for (unsigned len : { 100, 1500 })
		for (unsigned rings = 1; rings <= 4; rings *= 4) {
			loads.clear();
			for (unsigned q = 0; q < rings; q++)
				loads.push_back({ q, 126, len, len, Opt(), 1u << 30 });
			host_poll = feed;
			watch(100 * ms);
			size_t a = air_log.size();
			T b = busy_time, t = now;
			watch(2000 * ms);
			note("%4u bytes, %u rings: %zu frames, %.2f%% of the time on the air", len, rings,
			     air_log.size() - a, (busy_time - b) * 100.0 / (now - t));
			for (Load &l : loads)
				l.left = 0;
			quiet();
		}
	CHECK(!n_unknown && !pauses());
	check_end();
	counters();
}
static void t_just_full()
{
	/* 16 results at once each time: nothing is lost, but the firmware cannot know */
	par.agg = 16;
	loads.push_back({ 0, 120, 60, 1532, Opt(), 1u << 30 });
	loads.push_back({ 1, 60, 60, 1532, Opt(), 1u << 30 });
	loads[1].o.wcid = 2;
	host_poll = feed;
	watch(1000 * ms);
	loads[0].left = loads[1].left = 0;
	double air = busy_time * 100.0 / now;
	quiet();
	CHECK(!waiting() && !hw_overflow);
	check_end();
	counters();
	note("%.1f%% of the time on the air, %.0f%% of the results are kept", air,
	     n_valid * 100.0 / frames.size());
}

static void t_limit()
{
	/*
	 * The limit of the method: a result of an aggregate vanishes although the FIFO
	 * was not full. Nothing in the next one tells that. It has to end after PROOF_US
	 * and the time to empty the ring.
	 */
	quiet_errors = true;
	for (unsigned rings = 1; rings <= 4; rings *= 4) {
		static T lost_at;

		lost_at = 0;
		loads.clear();
		for (unsigned q = 0; q < rings; q++)
			loads.push_back({ q, 60, 1000, 1500, Opt(), 1u << 30 });
		host_poll = feed;
		uint16_t s = hr[0].next + 500;
		eat_result = [=](const Frame &f) {
			if (f.ring || f.seq != s)
				return false;
			lost_at = now;
			return true;
		};
		int before = err_kind["attribution"], unk = n_unknown;
		T last = 0;
		for (int i = 0, n = before; i < 20000; i++) {
			watch(100 * us);
			if (err_kind["attribution"] != n)
				last = now;
			n = err_kind["attribution"];
		}
		note("%u rings: %d results at a wrong frame in %.0f ms, %d unknown", rings,
		     err_kind["attribution"] - before, last ? (last - lost_at) / 200000.0 : 0,
		     n_unknown - unk);
#ifdef NEWFW
		CHECK(last - lost_at < 200 * ms);
#endif
		for (Load &l : loads)
			l.left = 0;
		quiet();
	}
	counters();
	errors -= err_kind["attribution"];
	check_end();
	note("at the end %d lost frames were told as sent, %d sent frames as lost", end_ok, end_loss);
}

/* --------------------------------------------------------------- pauses */
static void provoke(unsigned ring = 0)
{
	/* an aggregate that overflows the FIFO, and then no way out */
	int before = hw_overflow;

	par.dead_air = true;
	for (int k = 0; k < 20; k++)
		host_send(ring, 100);
	run(1 * ms);
	par.agg = 20;
	par.dead_air = false;
	for (int i = 0; i < 1000 && hw_overflow == before; i++)
		run(5 * us);
	CHECK(hw_overflow > before);
	par.agg = 12;
}
static void t_stop()
{
	par.pcnt_leak = 3;
	provoke();
	run(1 * ms);
	for (int k = 0; k < 40; k++)
		host_send(k % 4, 1500 + k);
	run(2 * ms);
#ifdef NEWFW
	CHECK(paused);
#endif
	/* the driver turns the DMA engine off first */
	write_reg(FW_CTRL, 0);
	CHECK(read_reg(FW_CTRL) == 0);
	leaks();
	for (int q = 0; q < 4; q++)
		CHECK(ring[q].put == ring[q].get && ring[q].part == NONE);
	/* and on again, with the counters of the host at 0 */
	par.pcnt_leak = 0;
	radio_reset();
	size_t from = frames.size();
	for (int q = 0; q < 6; q++)
		ctx[q] = dtx[q] = 0;
	write_reg(FW_CTRL, FW_RUN);
	for (int k = 0; k < 40; k++)
		host_send(k % 4, 1500 + k);
	run(50 * ms);
	for (size_t i = from; i < frames.size(); i++)
		CHECK(is(i, 2));
	check_end(from);
	counters();
}
static void t_stuck()
{
	/* TXRXQ_PCNT never gets to 0: no certainty, but the traffic goes on */
	par.pcnt_leak = 3;
	loads.push_back({ 1, 40, 1000, 1500, Opt(), 1u << 30 });
	loads[0].o.wcid = 2;
	host_poll = feed;
	watch(10 * ms);
	size_t before = air_log.size();
	T t0 = now;
	provoke();
	watch(8000 * ms);
	note("%.0f frames/s on the air, without the pauses it would be %.0f",
	     (air_log.size() - before) / ((now - t0) / 200e6),
	     1e6 / 15 / (100 + 1250 * 8 / par.mbit) * 15);
#ifdef NEWFW
	CHECK(stats[S_PAUSEMAX] < 710 * ms && stats[S_PAUSE] == 2);
#endif
	loads[0].left = 0;
	watch(3000 * ms);
	counters();
	note("%u frames still have no result", waiting());
	par.pcnt_leak = 0;
	watch(6000 * ms);
	CHECK(!waiting());
	check_end();
}
static void t_dead_air()
{
	/* nothing can be sent in the middle of a pause */
	for (T len : { 300 * ms, 900 * ms }) {
		for (int k = 0; k < 40; k++)
			host_send(1, 1500);
		provoke();
		par.dead_air = true;
		for (int k = 0; k < 300; k++)
			host_send(k % 4, rint_(60, 1532));
		watch(len);
#ifdef NEWFW
		CHECK(paused == (len < 500 * ms) && doubt);
#endif
		par.dead_air = false;
		watch(400 * ms);
		if (len < 500 * ms)
			CHECK(!waiting());
		watch(6000 * ms);
		CHECK(!waiting());
		uint32_t id = host_send(0, 100);
		run(5 * ms);
		CHECK(is(id, 2));
	}
	check_end();
	counters();
	note("doubt %d times, up to %.2f ms", doubt_n, doubt_max / 200000.0);
}
static void t_full_rings()
{
	/* more frames than there is room for in the middle of a pause, and beacons */
	next_beacon = now + 10 * ms;
	par.pcnt_leak = 1;
	provoke();
	int n[4] = {};
	for (int k = 0; k < 560; k++) {
		host_send(k % 4, 80);
		if (k % 50 == 0)
			watch(1 * ms);
		n[k % 4]++;
	}
	watch(300 * ms);
	CHECK(max_beacon_delay < 1 * ms);
#ifdef NEWFW
	CHECK(paused);
	CHECK(stats[S_TXDROP] >= 4 * (140 - 127));
#endif
	par.pcnt_leak = 0;
	watch(500 * ms);
	CHECK(!waiting());
	check_end(0, false);
	counters();
	note("the host knew of a beacon after %.2f ms at most", max_beacon_delay / 200000.0);
}
static void t_bar()
{
	std::vector<uint8_t> ba(32, 0);
	Opt o;

	ba[0] = 0x94;
	write_reg(RX_FILTER_CFG, DROP_ACK);
	air_rx(ba);
	run(1 * ms);
	CHECK(n_ba == 0);
	par.pcnt_leak = 1;
	provoke();
	o.bar = true, o.ampdu = false;
	uint32_t id = host_send(0, 72, o);
	run(200 * ms);
#ifdef NEWFW
	CHECK(paused && !frames[id].aired);
#endif
	par.pcnt_leak = 0;
	for (int i = 0; i < 1000 && !frames[id].aired; i++)
		run(20 * us);
	air_rx(ba);
	run(1 * ms);
	CHECK(frames[id].aired && n_ba == 1);
	run(150 * ms);
	air_rx(ba);
	run(1 * ms);
	CHECK(n_ba == 1);
	check_end();
}

/* ----------------------------------------------------------------- finding R3 */
static Opt manual(unsigned wcid = 1)
{
	Opt o;

	o.manual = true;
	o.wcid = wcid;
	return o;
}
static int results_for(uint32_t id)
{
	int n = 0;

	for (auto &e : log_)
		n += e.second == (frames[id].seq | frames[id].ring << 16);
	return n;
}
static void parts_from(uint16_t first)
{
	uint32_t i[12];

	keep_log = true;
	hr[0].next = hr[0].tail = first;
	/* one in order */
	i[0] = host_send(0, 1500, manual());
	head(i[0]), tail(i[0]);
	run(5 * ms);
	CHECK(is(i[0], 2));
	/* the case of the review: head 11, tail 10, tail 11 */
	i[1] = host_send(0, 1500, manual());
	i[2] = host_send(0, 1500, manual());
	frames[i[1]].link_lost = true;
	head(i[2]), tail(i[1]), tail(i[2]);
	run(5 * ms);
	CHECK(frames[i[2]].aired == 1 && is(i[2], 2) && results_for(i[2]) == 1);
	CHECK(unknown(i[1]) && results_for(i[1]) <= 1 && !frames[i[1]].aired);
	/* the head is lost, then its tail comes, and once more */
	i[3] = host_send(0, 1500, manual());
	frames[i[3]].link_lost = true;
	tail(i[3]), tail(i[3]);
	run(5 * ms);
	CHECK(unknown(i[3]) && results_for(i[3]) == 1);
	/* the tail is lost, and comes after the next frame */
	i[4] = host_send(0, 1500, manual());
	i[5] = host_send(0, 1500, manual());
	frames[i[4]].link_lost = true;
	head(i[4]), head(i[5]), tail(i[4]), tail(i[5]);
	run(5 * ms);
	CHECK(unknown(i[4]) && results_for(i[4]) == 1);
	CHECK(is(i[5], 2) && results_for(i[5]) == 1 && frames[i[5]].aired == 1);
	/* repeated head and tail, in the middle and at the end */
	i[6] = host_send(0, 1500, manual());
	head(i[6]), head(i[6]), tail(i[6]), tail(i[6]), head(i[6]), tail(i[6]);
	run(5 * ms);
	CHECK(is(i[6], 2) && results_for(i[6]) == 1 && frames[i[6]].aired == 1);
	/* the parts in the wrong order */
	i[7] = host_send(0, 1500, manual());
	frames[i[7]].link_lost = true;
	tail(i[7]), head(i[7]);
	run(5 * ms);
	CHECK(unknown(i[7]) && results_for(i[7]) == 1 && !frames[i[7]].aired);
	/* a whole old frame between the parts: it is sent, the host gave it up */
	i[8] = host_send(0, 300, manual());
	i[9] = host_send(0, 1500, manual());
	head(i[9]), whole(i[8]), whole(i[8]), tail(i[9]);
	run(5 * ms);
	CHECK(is(i[9], 2) && results_for(i[9]) == 1 && frames[i[9]].aired == 1);
	CHECK(unknown(i[8]) && !results_for(i[8]) && frames[i[8]].aired == 1);
	/* lengths that do not fit together */
	i[10] = host_send(0, 1500, manual());
	frames[i[10]].link_lost = true;
	head(i[10]), tail(i[10], 1484);
	i[11] = host_send(0, 1500, manual());
	frames[i[11]].link_lost = true;
	head(i[11]), tail(i[11], 1480, 1504);
	run(5 * ms);
	CHECK(unknown(i[10]) && results_for(i[10]) == 1 && !frames[i[10]].aired);
	CHECK(unknown(i[11]) && results_for(i[11]) == 1 && !frames[i[11]].aired);
	/* and all goes on, with short packets as well */
	for (int k = 0; k < 20; k++)
		host_send(0, 1500);
	run(20 * ms);
	for (size_t k = frames.size() - 20; k < frames.size(); k++)
		CHECK(is(k, 2) && results_for(k) == 1);
	check_end();
}
static void t_parts() { parts_from(9); }
static void t_parts_wrap()
{
	/* the numbers wrap at each of the steps once */
	for (unsigned k = 1; k < 14; k++) {
		frames.clear(), air_log.clear(), log_.clear(), label.clear();
		radio_reset();
		for (int q = 0; q < 6; q++)
			ctx[q] = dtx[q] = 0;
		write_reg(FW_CTRL, 0);
		write_reg(FW_CTRL, FW_RUN);
		parts_from(65536 - k);
	}
}
static void t_short_old()
{
	/* a compressed frame comes twice, or behind the next one */
	keep_log = true;
	std::vector<Pkt> held;
	host_send(0, 1000);
	run(2 * ms);
	for (int k = 0; k < 10; k++) {
		uint32_t a = host_send(0, 1000), b = host_send(0, 1000);
		CHECK(to_chip.size() == 2 && to_chip[0].d[15] == T_TX_SHORT);
		Pkt p = to_chip[0];
		if (k & 1) {
			to_chip.push_back(p);		/* twice */
		} else {
			std::swap(to_chip[0].d, to_chip[1].d);
			to_chip.push_back(p);		/* later, and twice */
			frames[a].out_of_order = true;
		}
		run(3 * ms);
		CHECK(is(b, 2) && results_for(b) == 1 && frames[b].aired == 1);
		CHECK(frames[a].aired == 1);
		if (k & 1)
			CHECK(is(a, 2) && results_for(a) == 1);
		else
			CHECK(unknown(a) && results_for(a) == 0);
	}
	CHECK(!no_start_seen);
	check_end();
}

/* ----------------------------------------------------------------- finding R5 */
static int big_packets;
static void t_ctrl()
{
	std::vector<uint8_t> rx(1550 - 16, 0);
	int n = 0;

	rx[0] = 0x88, rx[1] = 0x01;
	loads.push_back({ 0, 100, 60, 1532, Opt(), 1u << 30 });
	loads.push_back({ 3, 20, 60, 1532, Opt(), 1u << 30 });
	loads[1].o.wcid = 2;
	host_poll = [&]() {
		feed();
		if (++n % 25 == 0)
			air_rx(rx);
	};
	for (int i = 0; i < 40; i++) {
		uint32_t v = i & 1 ? FW_RUN | FW_LARGE : FW_RUN;

		write_reg(FW_CTRL, v);
		CHECK(read_reg(FW_CTRL) == v);
		watch(5 * ms);
	}
	loads[0].left = loads[1].left = 0;
	host_poll = nullptr;
	quiet();
	CHECK(!waiting() && !n_unknown && !n_skipped && n_rx > 100);
	check_end();
	counters();
}

#ifdef PATCHED
static void t_patch()
{
	/* with TEST_STALL_US this has to be right, with TEST_LOSE_STATUS
	 * the limit of the method shows */
	quiet_errors = true;
	for (int q = 0; q < 4; q++)
		loads.push_back({ (unsigned)q, 60, 60, 1532, Opt(), 1u << 30 });
	loads[3].o.ampdu = false;
	host_poll = feed;
	watch(6000 * ms);
	for (Load &l : loads)
		l.left = 0;
	quiet();
	CHECK(!waiting());
	check_end();
	counters();
	note("results at a wrong frame: %d; doubt %d times, up to %.2f ms", err_kind["attribution"],
	     doubt_n, doubt_max / 200000.0);
#ifdef TEST_LOSE_STATUS
	errors -= err_kind["attribution"];
#endif
}
#endif

/* ------------------------------------------------- the radio does not keep the order */
static void t_order()
{
	/* the case of the real log: broadcast frames between those of an aggregate */
	Opt b, o;

	par.p_fail = 0.3;
	b.wcid = 0, b.ack = false, b.ampdu = false;
	for (int i = 0; i < 400; i++) {
		par.dead_air = true;
		for (int k = 0; k < 12; k++)
			host_send(0, 200, k % 5 == 3 ? b : o);
		run(200 * us);
		par.dead_air = false;
		run(5 * ms);
	}
	CHECK(!waiting() && !n_unknown && !n_skipped && !pauses());
	check_end();
	counters();
}
static void t_streams()
{
	/* 5 stations, 2 TIDs, single frames and broadcast frames in each ring, no loss */
	for (int q = 0; q < 4; q++)
		for (unsigned k = 0; k < 12; k++) {
			Load l = { (unsigned)q, 60 + k * 5, 60, 1532, Opt(), 1u << 30 };

			l.o.wcid = k == 11 ? 0 : 1 + k / 2;
			l.o.ack = k != 11;
			l.o.tid = k & 1;
			l.o.ampdu = k != 11 && k / 2 != 4;
			loads.push_back(l);
		}
	host_poll = [] {
		/* one after the other, or the first would take all the room */
		for (int i = 0; i < 40; i++) {
			Load &l = loads[rng() % loads.size()];
			if (l.left && hr[l.ring].q.size() < 126)
				host_send(l.ring, rint_(l.min, l.max), l.o);
		}
	};
	for (int i = 0; i < 100; i++) {
		par.agg = rint_(1, 15);
		par.mbit = rint_(5, 130);
		par.p_fail = rnd() / 3;
		watch(50 * ms);
	}
	host_poll = nullptr;
	loads.clear();
	quiet();
	CHECK(!waiting() && !n_unknown && !n_skipped && !pauses());
	check_end();
	counters();
}
static void retry_load(double p_fail, unsigned tries, T t)
{
	par.tries = tries;
	par.p_fail = p_fail;
	for (int q = 0; q < 4; q++)
		for (unsigned k = 0; k < 2; k++) {
			loads.push_back({ (unsigned)q, 60 + 60 * k, 60, 1532, Opt(), 1u << 30 });
			loads.back().o.tid = k;
		}
	host_poll = feed;
	watch(t);
	host_poll = nullptr;
	loads.clear();
	quiet();
}
static int final_results()
{
	/* the end of each frame is known only now: when its result came it could still be tried */
	int all = 0, ok = 0;
	for (Frame &f : frames)
		all += !f.hw, ok += f.told == 2 && !f.told_ok;
	int before = errors;
	check_end();
	note("%d results at another frame; %d of %zu frames failed, %d told as failed; at the end %d lost "
	     "frames were told as sent, %d sent frames as lost", err_kind["attribution"], all, frames.size(),
	     ok, end_ok, end_loss);
	return errors - before;
}
static void t_retry()
{
	/*
	 * A frame of an aggregate that did not get through is sent again in the next one, so
	 * its result comes after those of newer frames. Only the block acks tell that.
	 */
	quiet_errors = true;
	retry_load(0.1, 4, 5000 * ms);
	final_results();
	CHECK(!waiting() && !n_unknown && !n_skipped && !pauses());
	counters();
}
static void t_retry_bad()
{
	/* a bad link: about one frame in ten fails for good */
	quiet_errors = true;
	retry_load(0.55, 4, 5000 * ms);
	final_results();
	CHECK(!waiting() && !n_unknown && !n_skipped && !pauses());
	counters();
}
static void t_retry_stall()
{
	/*
	 * The same with a main loop that stands still, so that results and block acks pile up.
	 * Sent and lost must not be mixed up here either.
	 */
	quiet_errors = true;
	host_poll = feed;
	par.tries = 4;
	par.p_fail = 0.4;
	for (int q = 0; q < 4; q++)
		for (unsigned k = 0; k < 2; k++) {
			loads.push_back({ (unsigned)q, 60 + 60 * k, 60, 1532, Opt(), 1u << 30 });
			loads.back().o.tid = k;
		}
	for (int i = 0; i < 200; i++) {
		watch(rint_(5, 25) * ms);
		send_ops({ 0x10180000 | OP_POLL, 1, 1, rint_(100, 5000) }, 1);
	}
	host_poll = nullptr;
	loads.clear();
	quiet();
	final_results();
	/* with two block acks at once a result can be at another frame that was sent too */
	errors -= err_kind["attribution"];
	CHECK(!waiting() && hw_overflow);
	counters();
}
static void t_ack_loss()
{
	/*
	 * The limit of the method: the radio has got a block ack, but there was no room to
	 * store it. The next one tells the same again, but the results do not wait for it.
	 */
	quiet_errors = true;
	par.ba_loss = 0.05;
	retry_load(0.3, 4, 5000 * ms);
	final_results();
	errors -= err_kind["attribution"] + err_kind["outcome"];
	CHECK(!waiting() && !n_unknown && !n_skipped && !pauses());
	counters();
}

/* ---------------------------------- the slow queue of the review of the firmware */
static void slow_ring(double mbit, double p_fail = 0)
{
	par.mbit = mbit;
	par.p_fail = p_fail;
	par.agg = 1;
	par.dead_air = true;
	Opt o;
	o.wcid = 2, o.ampdu = false;
	for (int k = 0; k < 20; k++)
		host_send(1, 72, o);
	o.wcid = 1;
	for (int k = 0; k < 20; k++)
		host_send(0, 72, o);
	o.wcid = 2;
	loads.push_back({ 1, 110, 1500, 1500, o, 1u << 30 });
	host_poll = feed;
	run(5 * ms);
	send_ops({ 0x10180000 | OP_POLL, 1, 1, 20000 }, 1);
	par.dead_air = false;
	run(20100 * us);
	int missing = 0;
	for (unsigned i = 0; i < 40; i++)
		missing += frames[i].hw_lost;
	CHECK(missing >= 3);
	o.wcid = 1;
	unsigned later[4];
	for (int i = 0; i < 5; i++) {
		for (int j = 0; j < 12; j++) {
			run(200 * ms);
			host_timeouts();
		}
		if (i < 4)
			later[i] = host_send(0, 200, o);
	}
	int good = 0;
	for (auto i : later)
		good += is(i, 2) && frames[i].aired == 1;
	note("%.1f Mbit/s, ring 1 always full: %d results lost, then %d of 4 frames have their result, "
	     "%d timeouts, longest pause %.0f ms", mbit, missing, good, n_timeout,
	     stats[S_PAUSEMAX] / 200000.0);
	CHECK(good == 4 && !n_timeout);
	loads[0].left = 0;
	quiet();
	CHECK(!waiting());
	check_end();
	counters();
}
static void t_slow1() { slow_ring(1); }
static void t_slow2() { slow_ring(2); }
static void t_slow5() { slow_ring(5.5); }

/* ---------------------------------------------------------------- random runs */
static unsigned seed;
static int mode;		/* 0: good link, 1: loses, moves and doubles packets */
static void t_random()
{
	rng.seed(seed * 2654435761u + mode);
	quiet_errors = true;
	par.pbf = rint_(1, 3) * 8192;
	par.result_gap = rint_(0, 3) * 20;
	par.tries = rint_(1, 4);
	next_beacon = now + rint_(0, 100) * ms;
	for (int q = 0; q < 4; q++) {
		int k = rint_(0, 3);
		for (int j = 0; j < k; j++) {
			unsigned a = rint_(60, 1532), b = rint_(60, 1532);
			Load l = { (unsigned)q, rint_(1, 126), std::min(a, b), std::max(a, b),
				   Opt(), 1u << 30 };

			if (rnd() < 0.5)
				l.min = 60, l.max = 160;
			l.o.wcid = rint_(1, 3);
			l.o.ampdu = rnd() < 0.7;
			l.o.ack = rnd() < 0.9;
			l.o.tid = rint_(0, 1);
			l.o.no_short = rnd() < 0.2;
			loads.push_back(l);
		}
	}
	static double burst;
	burst = rnd() < 0.5 ? 1 : 0.02;
	host_poll = []() {
		if (rnd() < burst)
			feed();
		if (rnd() < 0.002) {
			Opt o;

			o.bar = true, o.ampdu = false;
			unsigned q = rint_(0, 3);
			if (hr[q].q.size() < 126)
				host_send(q, 72, o);
		}
		if (rnd() < 0.02)
			air_rx(std::vector<uint8_t>(rint_(24, 1600), 0x88));
	};
	host_timeout = 2000 * ms;
	if (mode)
		par.eth_loss = rnd() * 0.02, par.eth_swap = rnd() * 0.02, par.eth_dup = rnd() * 0.02;
	for (int i = 0; i < 12; i++) {
		par.agg = rnd() < 0.4 ? rint_(16, 64) : rint_(1, 15);
		par.mbit = rint_(5, 130);
		par.p_fail = rnd() * (par.tries > 1 ? 0.6 : 0.3);
		if (rnd() < 0.4)
			send_ops({ 0x10180000 | OP_POLL, 1, 1, rint_(100, 5000) }, 1);
		else if (rnd() < 0.4)
			send_ops({ FW_CTRL | OP_WRITE, FW_RUN | (rng() & FW_LARGE) }, 1);
		par.dead_air = rnd() < 0.1;
		watch(rint_(1, 20) * ms);
		par.dead_air = false;
		host_timeouts();
	}
	for (Load &l : loads)
		l.left = 0;
	host_poll = nullptr;
	par.mbit = 50;
	par.eth_loss = par.eth_swap = par.eth_dup = 0;
	T end = now + 6000 * ms;
	while (now < end && waiting()) {
		watch(1 * ms);
		host_timeouts();
	}
	watch(8 * ms);
	if (!mode && n_timeout)
		fail("no result", "%d frames given up by the host", n_timeout);
	check_end(0, !mode);
	/* and it has to be in step again */
	for (int q = 0; q < 4; q++) {
		uint32_t id = host_send(q, 200);
		watch(3 * ms);
		if (!is(id, 2))
			fail("not in step", "ring %d", q);
	}
	printf("R %u %d %zu %d %d %d %d %u %.2f %.2f", seed, mode, frames.size(), n_valid, n_unknown,
	       n_skipped, hw_overflow, pauses(), doubt_max / 200000.0, max_beacon_delay / 200000.0);
	for (auto &e : err_kind) {
		std::string k = e.first;
		std::replace(k.begin(), k.end(), ' ', '-');
		printf(" %s=%d", k.c_str(), e.second);
	}
	printf("\n");
}

static const struct { const char *name; void (*fn)(); const char *what; } tests[] = {
	{ "row1", t_row1, "R1 table, row 1: 42 without a result, the radio gets empty" },
	{ "row2-single", t_row2_single, "R1 table, row 2: the last results did not fit into the FIFO; single frames" },
	{ "row2-full", t_row2_full, "R1 table, row 2: the result of 20 did not fit into the FIFO; aggregates" },
	{ "row34-single", t_row34_single, "R1 table, rows 3 and 4: ring 1 always busy; single frames" },
	{ "row34-agg", t_row34_agg, "R1 table, rows 3 and 4: ring 1 always busy; aggregates" },
	{ "burst", t_burst, "consecutive frames for one station, 32 in each aggregate" },
	{ "other", t_other, "the same in ring 0 with ring 1 always busy (30 frames)" },
	{ "other-full", t_other_full, "the same with 126 frames of 1500 bytes in ring 1" },
	{ "stall", t_stall, "overflow because the main loop waits 5 ms for a register" },
	{ "single-loss", t_single_loss, "limit: single results vanish without a full FIFO" },
	{ "normal", t_normal, "all rings under load without a loss: no doubt, no pause" },
	{ "cost", t_cost, "throughput without a loss" },
	{ "just-full", t_just_full, "16 results at once all the time, no loss" },
	{ "limit", t_limit, "limit: a result of an aggregate vanishes without a full FIFO, rings always busy" },
	{ "order", t_order, "broadcast frames that an aggregate passes over" },
	{ "streams", t_streams, "5 stations, 2 TIDs and broadcast frames in each ring, no loss" },
	{ "retry", t_retry, "frames of an aggregate are sent again, their results come late" },
	{ "retry-bad", t_retry_bad, "the same on a bad link" },
	{ "retry-stall", t_retry_stall, "the same with overflows and a main loop that stands still" },
	{ "ack-loss", t_ack_loss, "limit: the same, and 5 % of the block acks are not stored" },
	{ "slow1", t_slow1, "lost results while a ring is always full, 1 Mbit/s" },
	{ "slow2", t_slow2, "the same with 2 Mbit/s" },
	{ "slow5", t_slow5, "the same with 5.5 Mbit/s" },
	{ "stop", t_stop, "radio off and on during a pause" },
	{ "stuck", t_stuck, "the packet counter never gets to 0" },
	{ "dead-air", t_dead_air, "nothing can be sent for 0.3 and 0.9 s during a pause" },
	{ "full-rings", t_full_rings, "140 frames for each ring and beacons during a pause" },
	{ "bar", t_bar, "a BAR that waits for the end of a pause" },
	{ "parts", t_parts, "R3: frames in two parts" },
	{ "parts-wrap", t_parts_wrap, "R3: the same with the wrap of seq at each place" },
	{ "short-old", t_short_old, "R3: compressed frames twice and too late" },
#ifdef PATCHED
	{ "patch", t_patch, "all rings under load with test-lose-status.patch" },
#endif
	{ "ctrl", t_ctrl, "R5: FW_LARGE changes under load" },
};

int main(int argc, char **argv)
{
	int bad = 0;

	setvbuf(stdout, nullptr, _IOLBF, 0);
	if (argc > 1 && !strcmp(argv[1], "random")) {
		seed = atoi(argv[2]);
		mode = atoi(argv[3]);
		boot();
		t_random();
		return errors != 0;
	}
	for (auto &t : tests) {
		if (argc > 1 && strcmp(argv[1], t.name))
			continue;
		int st;

		fflush(stdout);
		if (!fork()) {
			boot();
			t.fn();
			fflush(stdout);
			_exit(errors ? 1 : 0);
		}
		wait(&st);
		printf("%s %s: %s%s\n", st ? "FAIL" : "ok  ", t.name, t.what,
		       WIFSIGNALED(st) ? " (crashed)" : "");
		bad += st != 0;
	}
	printf("%d failed\n", bad);
	return bad != 0;
}
