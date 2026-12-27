# test firmware: hardware counters, results that are read too late or thrown away
import sys
p=sys.argv[1]; s=open(p,newline='').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r("S_PROOF, S_MISFIT, S_NUM\n","""S_PROOF, S_MISFIT,
	/*
	 * Test: values from TX_STA_FIFO; frames with and without success after TX_STA_CNT1
	 * and TX_STA_CNT0
	 */
	S_VALUES, S_HWOK, S_HWFAIL, S_NUM
""")
r("""	while (n < MAX_STATUS && (v = REG(TX_STA_FIFO)) & STA_VALID) {
""","""	stats[S_HWOK] += REG(WMAC + 0x1710) & 0xffff;
	stats[S_HWFAIL] += REG(WMAC + 0x170c) & 0xffff;
#ifdef TEST_STALL_US
	{
		/* do not read TX_STA_FIFO for this time every 2 s: it overflows under load */
		static uint32_t t;

		if (count() - t > 2000000 * US)
			t = count();
		if (count() - t < TEST_STALL_US * US) {
			idle_since = count();	/* it may have some */
			return;
		}
	}
#endif
	while (n < MAX_STATUS && (v = REG(TX_STA_FIFO)) & STA_VALID) {
		stats[S_VALUES]++;
#ifdef TEST_LOSE_STATUS
		/* throw away every n-th value, as if it had never been there */
		if (stats[S_VALUES] % TEST_LOSE_STATUS == 0)
			continue;
#endif
""")
open(p,'w',newline='').write(s)
