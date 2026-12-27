// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * inicd - userspace host agent for the Ralink RT3352 "iNIC" Wi-Fi coprocessor
 *
 * The RT3352 sits on an Ethernet switch port and bridges its radio itself. The
 * host only has to answer its boot ROM (EtherType 0xffff), upload the profile
 * and the firmware in 1 KiB blocks, start it and watch its heartbeat.
 *
 * Two interfaces are used on purpose: the upload contains the Wi-Fi key and is
 * sent as broadcast, so it runs on a VLAN that only holds CPU and iNIC port.
 */
#define _GNU_SOURCE
#include <endian.h>
#include <errno.h>
#include <fcntl.h>
#include <net/if.h>
#include <arpa/inet.h>
#include <linux/if_ether.h>
#include <linux/if_packet.h>
#include <poll.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <syslog.h>
#include <time.h>
#include <unistd.h>

#define P_RACFG		0xffff
#define MAGIC		0x18142880u
#define FW_MAGIC	0x18140801u
#define BLOCK		1024
#define EEPROM_MAX	1024

#define T_BOOT		0x0001
#define T_ASYNC		0x0005
#define T_IWREQ		0x0007
#define T_STATUS	0x0008
#define T_SYNC		0x0009
#define T_RSP		0x8000

#define B_NOTIFY	1
#define B_INITCFG	2
#define B_UPLOAD	3
#define B_STARTUP	4

#define A_CONSOLE	0
#define A_HEARTBEAT	4
#define S_GET_MAC	0

#define IOCTL_SET	0x8be2
#define IW_POINT	1

#define RETRY_MS	60
#define FIRST_RETRY_MS	1000
#define RETRIES		10
#ifndef NOTIFY_MS
#define NOTIFY_MS	15000
#endif
#ifndef MAC_MS
#define MAC_MS		45000
#endif
#ifndef HEARTBEAT_MS
#define HEARTBEAT_MS	30000
#endif
#ifndef BACKOFF_MS
#define BACKOFF_MS	60000
#endif
#define MAX_FAILS	5

struct racfg {
	uint32_t magic;
	uint16_t type, id, len, seq, dev_id, dev_type, cmd_seq, flags;
	int32_t status;
	uint32_t rsvd[2];
	uint8_t data[];
} __attribute__((packed));

struct frame {
	uint8_t dst[6], src[6];
	uint16_t proto;
	struct racfg h;
} __attribute__((packed));

_Static_assert(sizeof(struct racfg) == 32, "racfg header must be 32 bytes");

enum state { WAIT_NOTIFY, SEND_PROFILE, SEND_FW, WAIT_MAC, RUN, BACKOFF };

struct link { const char *name; int fd, ifindex; uint8_t mac[6]; };
struct blob { uint8_t *p; size_t len; };

static struct link lboot, lrun;
static struct blob fw, prof, eeprom, profile;
static const char *reset_path, *hook, *mac_arg;
static int verbose, use_syslog;
static volatile sig_atomic_t quit;

static enum state state;
static struct blob *cur;
static size_t off, curlen;
static uint16_t seq;
static int retries, fails, late_notify;
static int64_t deadline;
static uint8_t chip_mac[6];

/* boot ROM header; the multicast source keeps bridges from learning it */
static const uint8_t boot_dst[6] = { 0xff, 0xff, 0xff, 0xff, 0xff, 0xff };
static const uint8_t boot_src[6] = { 0x01, 0x0c, 0x43, 0x00, 0x00, 0x00 };

static void msg(int prio, const char *fmt, ...)
{
	va_list ap;

	if (prio == LOG_DEBUG && !verbose)
		return;
	va_start(ap, fmt);
	if (use_syslog) {
		vsyslog(prio, fmt, ap);
	} else {
		vfprintf(stderr, fmt, ap);
		fputc('\n', stderr);
	}
	va_end(ap);
}

static void on_signal(int s) { (void)s; quit = 1; }

static int64_t now_ms(void)
{
	struct timespec t;

	clock_gettime(CLOCK_MONOTONIC, &t);
	return (int64_t)t.tv_sec * 1000 + t.tv_nsec / 1000000;
}

static uint32_t crc32_upd(uint32_t crc, const uint8_t *p, size_t n)
{
	crc = ~crc;
	while (n--) {
		crc ^= *p++;
		for (int i = 0; i < 8; i++)
			crc = (crc >> 1) ^ (0xedb88320u & -(crc & 1));
	}
	return ~crc;
}

static int read_file(const char *path, struct blob *b, size_t max)
{
	struct stat st;
	size_t got = 0;
	int fd = open(path, O_RDONLY | O_CLOEXEC);

	if (fd < 0 || fstat(fd, &st) || st.st_size <= 0 || (size_t)st.st_size > max)
		goto bad;
	b->p = malloc(st.st_size);
	if (!b->p)
		goto bad;
	while (got < (size_t)st.st_size) {
		ssize_t n = read(fd, b->p + got, st.st_size - got);

		if (n <= 0)
			goto bad;
		got += n;
	}
	b->len = got;
	close(fd);
	return 0;
bad:
	msg(LOG_ERR, "%s: cannot read (missing, empty or larger than %zu bytes)", path, max);
	if (fd >= 0)
		close(fd);
	return -1;
}

/* trailer: magic, payload crc, version[12], date[16], size */
static int check_fw(void)
{
	uint32_t magic, crc, size;
	const uint8_t *t;

	if (fw.len <= 40)
		return -1;
	t = fw.p + fw.len - 40;
	memcpy(&magic, t, 4);
	memcpy(&crc, t + 4, 4);
	memcpy(&size, t + 36, 4);
	if (le32toh(magic) != FW_MAGIC || le32toh(size) != fw.len - 40) {
		msg(LOG_ERR, "firmware: trailer missing or size mismatch");
		return -1;
	}
	if (crc32_upd(0, fw.p, fw.len - 40) != le32toh(crc)) {
		msg(LOG_ERR, "firmware: checksum mismatch");
		return -1;
	}
	msg(LOG_INFO, "firmware %.12s, date %.16s, %u bytes, checksum ok",
	    (const char *)t + 8, (const char *)t + 20, le32toh(size));
	return 0;
}

static int build_profile(void)
{
	size_t max = prof.len + 256 + eeprom.len, n = prof.len;
	const uint8_t *m = lrun.mac;

	profile.p = malloc(max);
	if (!profile.p)
		return -1;
	memcpy(profile.p, prof.p, n);
	profile.p[n++] = '\n';
	if (mac_arg)
		n += snprintf((char *)profile.p + n, max - n, "__SkipIfNotINIC__MAC=%s\n", mac_arg);
	n += snprintf((char *)profile.p + n, max - n,
		      "MiiMasterMac=%02x:%02x:%02x:%02x:%02x:%02x\n"
		      "__SkipIfNotINIC__BUILT_IN_BRIDGE=1\n",
		      m[0], m[1], m[2], m[3], m[4], m[5]);
	if (eeprom.len)
		n += snprintf((char *)profile.p + n, max - n,
			      "__SkipIfNotINIC__EXT_EEPROM_SIZE=%zu\n", eeprom.len);
	profile.p[n++] = 0;
	memcpy(profile.p + n, eeprom.p, eeprom.len);
	profile.len = n + eeprom.len;
	return 0;
}

static int open_link(struct link *l, const char *name)
{
	struct sockaddr_ll sa = { .sll_family = AF_PACKET, .sll_protocol = htons(P_RACFG) };
	struct packet_mreq mr = { .mr_type = PACKET_MR_PROMISC };
	struct ifreq ifr = { 0 };

	l->name = name;
	/* protocol 0: receive nothing until bound to the right interface */
	l->fd = socket(AF_PACKET, SOCK_RAW | SOCK_CLOEXEC | SOCK_NONBLOCK, 0);
	if (l->fd < 0)
		goto bad;
	snprintf(ifr.ifr_name, sizeof(ifr.ifr_name), "%s", name);
	if (ioctl(l->fd, SIOCGIFINDEX, &ifr))
		goto bad;
	l->ifindex = sa.sll_ifindex = mr.mr_ifindex = ifr.ifr_ifindex;
	if (ioctl(l->fd, SIOCGIFHWADDR, &ifr))
		goto bad;
	memcpy(l->mac, ifr.ifr_hwaddr.sa_data, 6);
	if (bind(l->fd, (struct sockaddr *)&sa, sizeof(sa)))
		goto bad;
	if (l == &lboot &&
	    setsockopt(l->fd, SOL_PACKET, PACKET_ADD_MEMBERSHIP, &mr, sizeof(mr)))
		goto bad;
	return 0;
bad:
	msg(LOG_ERR, "%s: %s", name, strerror(errno));
	return -1;
}

/* "network restart" recreates br-lan: follow it to the new interface */
static void follow_link(struct link *l)
{
	unsigned int idx = if_nametoindex(l->name);

	if (!idx || (idx == (unsigned int)l->ifindex && l->fd >= 0))
		return;
	if (l->fd >= 0)
		close(l->fd);
	if (open_link(l, l->name)) {
		if (l->fd >= 0)
			close(l->fd);
		l->fd = -1;
		return;
	}
	msg(LOG_INFO, "%s was recreated, reattached", l->name);
}

static void send_cmd(struct link *l, const uint8_t *dst, const uint8_t *src,
		     uint16_t type, uint16_t id, uint16_t sq, uint16_t cseq,
		     uint16_t dtype, const void *data, size_t len)
{
	uint8_t buf[sizeof(struct frame) + BLOCK] = { 0 };
	struct frame *f = (struct frame *)buf;

	memcpy(f->dst, dst, 6);
	memcpy(f->src, src, 6);
	f->proto = htons(P_RACFG);
	f->h.magic = htole32(MAGIC);
	f->h.type = htole16(type);
	f->h.id = htole16(id);
	f->h.len = htole16(len);
	f->h.seq = htole16(sq);
	f->h.cmd_seq = htole16(cseq);
	f->h.dev_type = htole16(dtype);
	if (len)
		memcpy(f->h.data, data, len);
	len += sizeof(*f);
	if (len < ETH_ZLEN)
		len = ETH_ZLEN;
	if (send(l->fd, buf, len, 0) < 0)
		msg(LOG_WARNING, "%s: send: %s", l->name, strerror(errno));
}

/* equivalent of "iwpriv <if> set <text>" */
static void send_set(const char *text)
{
	static uint16_t cseq;
	uint8_t b[128] = { 0 };
	size_t n = strlen(text), end = 4 + ((n + 1) & ~(size_t)1);
	uint16_t v = htole16(n);

	if (end + 2 > sizeof(b))
		return;
	memcpy(b, &v, 2);
	memcpy(b + 4, text, n);
	send_cmd(&lrun, chip_mac, lrun.mac, T_IWREQ, IOCTL_SET, 0, cseq++, IW_POINT, b, end + 2);
}

static void run_hook(const char *arg)
{
	pid_t pid;

	if (!hook)
		return;
	pid = fork();
	if (!pid) {
		execl(hook, hook, arg, (char *)NULL);
		_exit(127);
	}
	if (pid > 0) {
		int st = 0;

		while (waitpid(pid, &st, 0) < 0 && errno == EINTR)
			;
		if (st)
			msg(LOG_WARNING, "hook '%s %s' failed (status %d)", hook, arg, st);
	}
}

static void set_reset(int run)
{
	int fd;

	if (!reset_path)
		return;
	fd = open(reset_path, O_WRONLY | O_CLOEXEC);
	if (fd < 0 || write(fd, run ? "1" : "0", 1) != 1)
		msg(LOG_ERR, "%s: %s", reset_path, strerror(errno));
	if (fd >= 0)
		close(fd);
}

static void restart(void)
{
	state = WAIT_NOTIFY;
	set_reset(0);
	/* the LAN MAC address is part of the profile and may have changed */
	free(profile.p);
	if (build_profile()) {
		msg(LOG_ERR, "out of memory");
		quit = 1;
		return;
	}
	run_hook("boot");
	usleep(500000);
	set_reset(1);
	deadline = now_ms() + NOTIFY_MS;
	msg(LOG_INFO, "reset released, waiting for boot ROM on %s", lboot.name);
}

static void fail(const char *why)
{
	msg(LOG_WARNING, "%s", why);
	if (++fails >= MAX_FAILS) {
		msg(LOG_ERR, "giving up for %d s", BACKOFF_MS / 1000);
		fails = 0;
		set_reset(0);
		run_hook("boot");
		state = BACKOFF;
		deadline = now_ms() + BACKOFF_MS;
		return;
	}
	restart();
}

static void send_block(void)
{
	send_cmd(&lboot, boot_dst, boot_src, T_BOOT,
		 state == SEND_PROFILE ? B_INITCFG : B_UPLOAD, seq, 0, 0,
		 cur->p + off, curlen);
	deadline = now_ms() + (state == SEND_PROFILE && !seq ? FIRST_RETRY_MS : RETRY_MS);
}

static void begin(enum state s)
{
	state = s;
	cur = s == SEND_PROFILE ? &profile : &fw;
	off = 0;
	seq = 0;
	retries = RETRIES;
	curlen = cur->len < BLOCK ? cur->len : BLOCK;
	send_block();
}

static void advance(void)
{
	off += curlen;
	seq++;
	retries = RETRIES;
	if (off < cur->len) {
		curlen = cur->len - off < BLOCK ? cur->len - off : BLOCK;
		send_block();
	} else if (state == SEND_PROFILE) {
		msg(LOG_INFO, "profile sent (%u blocks), sending firmware", seq);
		begin(SEND_FW);
	} else {
		msg(LOG_INFO, "firmware sent (%u blocks), starting it", seq);
		send_cmd(&lboot, boot_dst, boot_src, T_BOOT, B_STARTUP, 0, 0, 0, NULL, 0);
		state = WAIT_MAC;
		late_notify = 0;
		deadline = now_ms() + MAC_MS;
	}
}

static void handle_boot(const struct racfg *h, uint16_t len)
{
	uint16_t id = le16toh(h->id), want;

	if (id == B_NOTIFY) {
		if (state == WAIT_NOTIFY) {
			msg(LOG_INFO, "boot ROM found, sending profile");
			begin(SEND_PROFILE);
		} else if (state == WAIT_MAC && ++late_notify > 5) {
			fail("firmware did not start, boot ROM is back");
		}
		return;
	}
	if (state != SEND_PROFILE && state != SEND_FW)
		return;
	want = state == SEND_PROFILE ? B_INITCFG : B_UPLOAD;
	if (id != want || le16toh(h->seq) != seq)
		return;		/* late duplicate */
	if (len > curlen || memcmp(h->data, cur->p + off, len)) {
		fail("block came back corrupted");
		return;
	}
	advance();
}

static int parse_mac(const char *s, uint8_t *m)
{
	return sscanf(s, "%2hhx:%2hhx:%2hhx:%2hhx:%2hhx:%2hhx",
		      &m[0], &m[1], &m[2], &m[3], &m[4], &m[5]) == 6 ? 0 : -1;
}

static void handle_up(const struct racfg *h, uint16_t len)
{
	char mac[18] = "";

	if (state != WAIT_MAC || len < 17)
		return;
	memcpy(mac, h->data, 17);
	if (parse_mac(mac, chip_mac)) {
		msg(LOG_WARNING, "ignoring malformed MAC reply");
		return;
	}
	state = RUN;
	fails = 0;
	deadline = now_ms() + HEARTBEAT_MS;
	run_hook("run");
	msg(LOG_NOTICE, "RT3352 is up, MAC %s", mac);
	send_set("RadioOn=1");
}

static void console(const struct racfg *h, uint16_t len)
{
	char line[BLOCK + 1];
	size_t n = 0;

	for (uint16_t i = 0; i < len && h->data[i]; i++) {
		uint8_t c = h->data[i];

		if (c == '\n' || c == '\r') {
			line[n] = 0;
			if (n)
				msg(LOG_DEBUG, "chip: %s", line);
			n = 0;
		} else {
			line[n++] = c >= 0x20 && c < 0x7f ? c : '.';
		}
	}
	line[n] = 0;
	if (n)
		msg(LOG_DEBUG, "chip: %s", line);
}

static void receive(struct link *l)
{
	uint8_t buf[2048];

	for (;;) {
		struct sockaddr_ll from;
		socklen_t fl = sizeof(from);
		struct frame *f = (struct frame *)buf;
		ssize_t n = recvfrom(l->fd, buf, sizeof(buf), 0, (struct sockaddr *)&from, &fl);
		uint16_t type, id, len;

		if (n < 0)
			return;
		if (from.sll_pkttype == PACKET_OUTGOING || n < (ssize_t)sizeof(*f) ||
		    f->proto != htons(P_RACFG) || le32toh(f->h.magic) != MAGIC)
			continue;
		len = le16toh(f->h.len);
		if (len > n - (ssize_t)sizeof(*f))
			continue;
		/* anyone on the LAN can send this EtherType: accept only the chip there */
		if (l == &lrun && (state != RUN || memcmp(f->src, chip_mac, 6)))
			continue;
		type = le16toh(f->h.type);
		id = le16toh(f->h.id);

		if (l == &lboot && (type & ~T_RSP) == T_BOOT) {
			handle_boot(&f->h, len);
		} else if (type == (T_ASYNC | T_RSP) && id == A_CONSOLE) {
			console(&f->h, len);
		} else if (l == &lboot && type == (T_SYNC | T_RSP) && id == S_GET_MAC) {
			handle_up(&f->h, len);
		} else if (type == (T_STATUS | T_RSP) && le32toh(f->h.status)) {
			msg(LOG_WARNING, "chip rejected command %04x: %d", id,
			    (int32_t)le32toh(f->h.status));
		}
		if (state == RUN && type == (T_ASYNC | T_RSP) && id == A_HEARTBEAT)
			deadline = now_ms() + HEARTBEAT_MS;
	}
}

static void timeout(void)
{
	switch (state) {
	case SEND_PROFILE:
	case SEND_FW:
		if (retries-- > 0)
			send_block();
		else
			fail("no answer to upload block");
		break;
	case WAIT_NOTIFY:
		fail("no sign of the boot ROM");
		break;
	case WAIT_MAC:
		fail("firmware started but did not report");
		break;
	case RUN:
		fail("heartbeat lost");
		break;
	case BACKOFF:
		restart();
		break;
	}
}

static int usage(void)
{
	fprintf(stderr,
		"usage: inicd -b <boot if> -r <lan if> -f <firmware> -p <profile>\n"
		"             [-e <eeprom>] [-m <mac>] [-g <reset gpio value file>]\n"
		"             [-k <hook>] [-s (syslog)] [-v] [-c (check files only)]\n");
	return 2;
}

int main(int argc, char **argv)
{
	const char *b = NULL, *r = NULL, *fp = NULL, *pp = NULL, *ep = NULL;
	struct sigaction sa = { .sa_handler = on_signal };
	uint8_t tmp[6];
	int c, check = 0;

	while ((c = getopt(argc, argv, "b:r:f:p:e:m:g:k:svc")) != -1) {
		switch (c) {
		case 'b': b = optarg; break;
		case 'r': r = optarg; break;
		case 'f': fp = optarg; break;
		case 'p': pp = optarg; break;
		case 'e': ep = optarg; break;
		case 'm': mac_arg = optarg; break;
		case 'g': reset_path = optarg; break;
		case 'k': hook = optarg; break;
		case 's': use_syslog = 1; break;
		case 'v': verbose = 1; break;
		case 'c': check = 1; break;
		default: return usage();
		}
	}
	if (!fp || (!check && (!b || !r || !pp)))
		return usage();
	if (mac_arg && (strlen(mac_arg) != 17 || parse_mac(mac_arg, tmp)))
		return usage();
	if (use_syslog)
		openlog("inicd", LOG_PID, LOG_DAEMON);
	if (read_file(fp, &fw, 1 << 20) || check_fw())
		return 1;
	if (check)
		return 0;
	if (read_file(pp, &prof, 16384) || (ep && read_file(ep, &eeprom, EEPROM_MAX)))
		return 1;
	if (open_link(&lboot, b) || open_link(&lrun, r))
		return 1;
	sigaction(SIGTERM, &sa, NULL);
	sigaction(SIGINT, &sa, NULL);

	restart();
	while (!quit) {
		struct pollfd pf[2] = { { lboot.fd, POLLIN, 0 }, { lrun.fd, POLLIN, 0 } };
		int64_t left = deadline - now_ms();

		if (left <= 0) {
			timeout();
			continue;
		}
		if (poll(pf, 2, left < 1000 ? (int)left : 1000) < 0 && errno != EINTR)
			break;
		if (pf[0].revents & (POLLERR | POLLNVAL) || pf[1].revents & (POLLERR | POLLNVAL)) {
			int e = 0;
			socklen_t el = sizeof(e);

			/* fetch and clear the pending error, e.g. interface went down */
			getsockopt(lboot.fd, SOL_SOCKET, SO_ERROR, &e, &el);
			getsockopt(lrun.fd, SOL_SOCKET, SO_ERROR, &e, &el);
			usleep(100000);
		}
		receive(&lboot);
		receive(&lrun);
		follow_link(&lboot);
		follow_link(&lrun);
	}
	msg(LOG_INFO, "stopping, RT3352 held in reset");
	set_reset(0);
	run_hook("boot");
	return 0;
}
