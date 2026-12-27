# test only: log of frames, results, block acks and reports in the RAM of the chip
import sys
p=sys.argv[1]; s=open(p).read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r("static uint32_t stats[S_NUM];","""static uint32_t stats[S_NUM];
#define LOGMEM ((volatile uint32_t *)0xa0400000)
static uint32_t logn;
static void lg(uint32_t a, uint32_t b)
{
	if (logn >= 500000)
		return;
	LOGMEM[2 + 2 * logn] = a;
	LOGMEM[3 + 2 * logn] = b;
	LOGMEM[0] = ++logn;
}""")
# frame: 1, ring 2, 0, SN 12, FC 8, TID 4, 3, AMPDU 1 | seq 16, fields 16
r("	expect[q].open++;\n","""	lg(0x80000000 | q << 29 | ((REG(p0 + 36) >> 20) << 16) | (REG(p0 + 16) & 255) << 8 |
	   (REG(p0 + 40) & 15) << 4 | (REG(p0) >> 4 & 1),
	   id | (w1 & 0xff00) | (w1 & 1) << 7 | w1 >> 28 << 1);
	expect[q].open++;
""")
# result: 0, ring 2, 0, ext 12 low, time 16 (us/4) | value
r("	while (n < MAX_STATUS && (v = REG(TX_STA_FIFO)) & STA_VALID) {\n","""	for (;;) {
		uint32_t x;

		if (n >= MAX_STATUS)
			break;
		x = REG(WMAC + 0x1798);
		v = REG(TX_STA_FIFO);
		if (!(v & STA_VALID))
			break;
		lg(STA_QUEUE(v) << 29 | (x & 0xfff) << 16 | (count() / 800 & 0xffff), v);
""")
# block ack: 0x10000000 | TID << 24 | wcid << 16 | SSC, low bitmap; 0x11000000 | time, high bitmap
r("	if (len <= RXWI_SIZE || len > WBUFSZ) {\n","""	if (WBUF(buf)[RXWI_SIZE] == FC_BA) {
		volatile uint16_t *h = (volatile uint16_t *)(WBUF(buf) + RXWI_SIZE);

		lg(0x10000000 | (h[8] >> 12) << 20 | (wi & 255) << 12 | h[9] >> 4, h[10] | h[11] << 16);
		lg(0x12000000 | (count() / 800 & 0xffff), h[12] | h[13] << 16);
	}
	if (len <= RXWI_SIZE || len > WBUFSZ) {
""")
# report: 0x14000000 | ring << 16 | seq, value
r("		if (f & FRAME_LATE)\n			continue;\n","		if (f & FRAME_LATE)\n			continue;\n		lg(0x14000000 | q << 16 | f >> 16, expect[q].sta[i]);\n")
# the log starts again when the rings start
r("static void hello(uint16_t seq)\n{\n","static void hello(uint16_t seq)\n{\n	LOGMEM[0] = 0;\n	logn = 0;\n")
open(p,'w').write(s)
