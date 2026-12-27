/* TEST ONLY: stand-ins for the kernel, just enough for the TX functions of rt2800eth.c */
#include <assert.h>
#include <errno.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef uint8_t u8; typedef uint16_t u16; typedef uint32_t u32; typedef int16_t s16; typedef uint64_t u64;
typedef uint16_t __le16, __be16; typedef uint32_t __le32; typedef unsigned gfp_t;
#define __packed __attribute__((packed))
#define __aligned(x) __attribute__((aligned(x)))
#define __force
#define ETH_ALEN 6
#define ETH_HLEN 14
#define ETH_DATA_LEN 1500
#define ETH_FRAME_LEN 1514
#define ETH_ZLEN 60
#define ETH_P_8021Q 0x8100
#define VLAN_HLEN 4
#define EEPROM_SIZE 0x200
#define HZ 1000
#define BIT(n) (1ul << (n))
#define ARRAY_SIZE(a) (sizeof(a) / sizeof(*(a)))
#define ALIGN(x, a) (((x) + (a) - 1) & ~((a) - 1u))
#define max_t(t, a, b) ((t)(a) > (t)(b) ? (t)(a) : (t)(b))
#define ilog2(x) (__builtin_ctz(x))
#define rol32(v, n) ((u32)(v) << (n) | (u32)(v) >> (32 - (n)))
static inline u32 hash_32(u32 v, int b) { return v * 0x61C88647u >> (32 - b); }
#define cpu_to_le16(x) ((u16)(x))
#define cpu_to_le32(x) ((u32)(x))
#define le16_to_cpu(x) ((u16)(x))
#define le32_to_cpu(x) ((u32)(x))
#define htons(x) __builtin_bswap16(x)
#define READ_ONCE(x) (x)
#define WRITE_ONCE(x, v) ((x) = (v))
#define WARN_ON_ONCE(c) ({ bool _c = (c); assert(!_c); _c; })
#define GFP_ATOMIC 0
extern unsigned long jiffies;
#define time_before_eq(a, b) ((long)((a) - (b)) <= 0)
#define msecs_to_jiffies(x) (x)

/* locks: only one thread here, but count whether they are held */
typedef struct { int held; } spinlock_t;
#define spin_lock_bh(l) do { assert(!(l)->held); (l)->held = 1; } while (0)
#define spin_unlock_bh(l) do { assert((l)->held); (l)->held = 0; } while (0)
#define lockdep_assert_held(l) assert((l)->held)
static inline void local_bh_disable(void) {}
static inline void local_bh_enable(void) {}
static inline void synchronize_net(void) {}
struct mutex { int x; }; struct completion { int x; }; struct notifier_block { int x; }; struct gpio_desc;
struct packet_type { int x; }; struct delayed_work { int x; }; struct sk_buff_head { int x; };
typedef int wait_queue_head_t; struct ieee80211_hw { void *priv; }; struct device { void *drvdata; };
#define dev_get_drvdata(d) ((d)->drvdata)
struct ethhdr { u8 h_dest[6], h_source[6]; __be16 h_proto; } __packed;
#define ether_addr_copy(d, s) memcpy(d, s, 6)
struct net_device { u8 dev_addr[6]; };
#define LL_RESERVED_SPACE(d) 32

#define DECLARE_KFIFO(name, type, size) struct { type b[size]; unsigned int in, out; } name
#define kfifo_put(f, v) ({ bool _r = (f)->in - (f)->out < ARRAY_SIZE((f)->b); if (_r) (f)->b[(f)->in++ % ARRAY_SIZE((f)->b)] = (v); _r; })
#define kfifo_get(f, v) ({ bool _r = (f)->in != (f)->out; if (_r) *(v) = (f)->b[(f)->out++ % ARRAY_SIZE((f)->b)]; _r; })
#define kfifo_reset(f) ((f)->in = (f)->out = 0)

/* sk_buff: the rules of skb_clone(), skb_cloned() and pskb_expand_head() */
struct shared { int dataref; };
struct sk_buff {
	int users, cloned;
	u8 *head, *data; unsigned int len, size;	/* size: without struct shared */
	struct net_device *dev; u16 protocol; int priority, ip_summed, vlan;
	__attribute__((aligned(8))) u8 cb[48];
	int magic, frame;		/* of the model: number of the frame or the packet */
};
#define TC_PRIO_CONTROL 7
#define CHECKSUM_NONE 0
#define SHINFO(s) ((struct shared *)((s)->head + (s)->size))
extern int skbs, bufs, fail_unclone, fail_clone, n_unclone, n_nomem;
static inline struct sk_buff *alloc_skb(unsigned int n, gfp_t g)
{
	struct sk_buff *s;

	if (fail_clone && rand() % fail_clone == 0)
		return NULL;
	n = ALIGN(n, 8u);
	s = calloc(1, sizeof(*s));
	s->head = s->data = malloc(n + sizeof(struct shared)); s->size = n; s->users = 1; s->magic = 0x5b;
	SHINFO(s)->dataref = 1; skbs++; bufs++;
	return s;
}
#define skb_headroom(s) ((unsigned int)((s)->data - (s)->head))
#define skb_reserve(s, n) ((s)->data += (n))
static inline void *skb_put(struct sk_buff *s, unsigned int n) { void *p = s->data + s->len; s->len += n; assert(skb_headroom(s) + s->len <= s->size); return p; }
static inline void *skb_push(struct sk_buff *s, unsigned int n) { assert(skb_headroom(s) >= n); s->len += n; return s->data -= n; }
static inline void *skb_pull(struct sk_buff *s, unsigned int n) { assert(s->len >= n); s->len -= n; return s->data += n; }
#define skb_trim(s, n) ((s)->len = (s)->len > (n) ? (n) : (s)->len)
#define skb_is_nonlinear(s) false
#define skb_reset_mac_header(s) do { } while (0)
#define skb_set_network_header(s, n) do { } while (0)
#define __vlan_hwaccel_put_tag(s, p, v) ((s)->vlan = (v))
#define skb_cloned(s) ((s)->cloned && SHINFO(s)->dataref != 1)
static inline void put_data(struct sk_buff *s) { if (!--SHINFO(s)->dataref) { free(s->head); bufs--; } }
static inline void kfree_skb(struct sk_buff *s)
{
	if (!s)
		return;
	assert(s->magic == 0x5b && s->users > 0);
	if (--s->users)
		return;
	put_data(s); s->magic = 0; free(s); skbs--;
}
#define dev_kfree_skb_any kfree_skb
#define skb_get(s) ((s)->users++)
static inline struct sk_buff *skb_clone(struct sk_buff *s, gfp_t g)
{
	struct sk_buff *n;

	if (fail_clone && rand() % fail_clone == 0)
		return NULL;
	n = malloc(sizeof(*n)); *n = *s; n->users = 1; n->cloned = s->cloned = 1; SHINFO(s)->dataref++; skbs++;
	return n;
}
static inline struct sk_buff *skb_copy_expand(struct sk_buff *s, int h, int t, gfp_t g)
{
	struct sk_buff *n = alloc_skb(h + s->len + t, g);

	if (!n)
		return NULL;
	skb_reserve(n, h); memcpy(skb_put(n, s->len), s->data, s->len); memcpy(n->cb, s->cb, sizeof(n->cb));
	return n;
}
static inline int skb_unclone(struct sk_buff *s, gfp_t g)
{
	u8 *old = s->head, *new;

	if (!skb_cloned(s))
		return 0;
	assert(s->users == 1);				/* BUG_ON(skb_shared(skb)) */
	if (fail_unclone && rand() % fail_unclone == 0) {
		n_nomem++;
		return -12;
	}
	new = malloc(s->size + sizeof(struct shared)); bufs++; n_unclone++;
	memcpy(new, old, skb_headroom(s) + s->len);
	((struct shared *)(new + s->size))->dataref = 1;
	put_data(s); s->data = new + (s->data - old); s->head = new; s->cloned = 0;
	return 0;
}
#define NETDEV_TX_BUSY 16
int __dev_direct_xmit(struct sk_buff *skb, u16 q);
int dev_queue_xmit(struct sk_buff *skb);

/* 802.11 and rt2x00 */
enum { IEEE80211_AC_VO, IEEE80211_AC_VI, IEEE80211_AC_BE, IEEE80211_AC_BK };
enum { QID_AC_VO, QID_AC_VI, QID_AC_BE, QID_AC_BK, QID_RX };
#define NUM_TX_QUEUES 4
struct ieee80211_hdr { __le16 frame_control, duration_id; u8 addr1[6], addr2[6], addr3[6]; __le16 seq_ctrl; u8 addr4[6]; } __packed;
#define ieee80211_is_data_present(fc) (((fc) & 0x4c) == 0x08)
#define ieee80211_is_back_req(fc) (((fc) & 0xfc) == 0x84)
static inline unsigned int ieee80211_hdrlen(__le16 fc) { return (fc & 0x8c) == 0x88 ? 26 : (fc & 0xfc) == 0x84 ? 16 : 24; }
#define IEEE80211_TX_CTL_REQ_TX_STATUS 1u
struct ieee80211_tx_info { u32 flags; };
#define IEEE80211_SKB_CB(s) ((struct ieee80211_tx_info *)(s)->cb)
struct skb_frame_desc { u32 dummy; void *desc; unsigned int desc_len; };
#define get_skb_frame_desc(s) ((struct skb_frame_desc *)((s)->cb + 8))
enum { ENTRY_DATA_PENDING, ENTRY_DATA_IO_FAILED, ENTRY_DATA_STATUS_PENDING, ENTRY_OWNER_DEVICE_DATA };
#define test_bit(n, p) (!!(*(p) & BIT(n)))
#define set_bit(n, p) (*(p) |= BIT(n))
#define clear_bit(n, p) (*(p) &= ~BIT(n))
#define test_and_clear_bit(n, p) ({ bool _b = test_bit(n, p); clear_bit(n, p); _b; })
enum queue_index { Q_INDEX, Q_INDEX_DMA_DONE, Q_INDEX_DONE, Q_INDEX_MAX };
struct data_queue; struct napi_struct { int scheduled, enabled; }; struct hrtimer { int queued; };
struct queue_entry { unsigned long flags, last_action; struct data_queue *queue; struct sk_buff *skb; unsigned int entry_idx; void *priv_data; };
struct rt2x00_dev {
	struct device *dev; struct ieee80211_hw *hw; unsigned long flags; unsigned int extra_tx_headroom;
	struct napi_struct napi; struct hrtimer txstatus_timer; struct data_queue *q; DECLARE_KFIFO(txstatus_fifo, u32, 512);
};
struct data_queue { struct rt2x00_dev *rt2x00dev; struct queue_entry *entries; int qid; spinlock_t tx_lock; unsigned int limit, length, index[Q_INDEX_MAX]; };
#define rt2x00queue_get_tx_queue(d, i) (&(d)->q[i])
#define rt2x00queue_get_entry(qu, i) (&(qu)->entries[(qu)->index[i]])
#define rt2x00queue_empty(qu) ((qu)->length == 0)
#define tx_queue_for_each(d, e) for ((e) = (d)->q; (e) < (d)->q + 4; (e)++)
static const u8 ac2hwq[] = { 3, 2, 0, 1 };
#define rt2x00_ac_to_hwq(ac) (ac2hwq[ac])
enum { DEVICE_STATE_FLUSHING, DEVICE_STATE_ENABLED_RADIO };
enum { TXDONE_UNKNOWN, TXDONE_FAILURE };
struct txdone_entry_desc { unsigned long flags; int retry; };
#define TX_STA_FIFO_VALID 0x1u
#define TX_STA_FIFO_PID_QUEUE 0x6u
#define rt2x00_get_field32(v, f) (((v) & (f)) >> __builtin_ctz(f))
#define napi_schedule(n) ((n)->scheduled = 1)
#define napi_synchronize(n) do { } while (0)
#define napi_disable(n) ((n)->enabled = 0)
#define napi_enable(n) ((n)->enabled = 1)
#define hrtimer_is_queued(t) ((t)->queued)
#define hrtimer_start(t, x, m) ((t)->queued = 1)
#define HRTIMER_MODE_REL 0
void rt2x00lib_dmadone(struct queue_entry *entry);
void rt2x00lib_txdone_noinfo(struct queue_entry *entry, u32 status);
void rt2x00lib_txdone_unreported(struct queue_entry *entry);
void rt2x00lib_txdone_nomatch(struct queue_entry *entry, struct txdone_entry_desc *txdesc);
void ieee80211_free_txskb(struct ieee80211_hw *hw, struct sk_buff *skb);
void rt2800_txdone(struct rt2x00_dev *rt2x00dev, unsigned int quota);
