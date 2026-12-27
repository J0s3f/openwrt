/* SPDX-License-Identifier: GPL-2.0-or-later */
/* port 5005: sends like tput and prints once a second what the kernel knows about the connection */
#include <arpa/inet.h>
#include <linux/tcp.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>
static unsigned ms(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1000 + t.tv_nsec / 1000000; }
int main(void)
{
	static char b[65536]; struct sockaddr_in a = { .sin_family = AF_INET, .sin_port = htons(5005) };
	int one = 1, s = socket(AF_INET, SOCK_STREAM, 0), c; signal(SIGPIPE, SIG_IGN); alarm(200);
	setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one)); bind(s, (void *)&a, sizeof(a)); listen(s, 1); c = accept(s, 0, 0);
	struct tcp_info o = { 0 }, i; unsigned t = ms(), n;
	while (send(c, b, sizeof(b), 0) > 0) {
		if ((n = ms()) - t < 1000) continue;
		socklen_t l = sizeof(i); memset(&i, 0, l); getsockopt(c, IPPROTO_TCP, TCP_INFO, &i, &l);
		printf("%3u Mbit/s rtt %u/%u ms cwnd %u flight %u window %u KB unsent %u KB retr %u rate %llu Mbit | limit ms: window %llu buffer %llu full %llu ca %u reord %u\n",
			(unsigned)((i.tcpi_bytes_acked - o.tcpi_bytes_acked) * 8 / 1000 / (n - t)), i.tcpi_rtt / 1000, i.tcpi_min_rtt / 1000, i.tcpi_snd_cwnd, i.tcpi_unacked, i.tcpi_snd_wnd / 1024, i.tcpi_notsent_bytes / 1024,
			i.tcpi_total_retrans - o.tcpi_total_retrans, (unsigned long long)i.tcpi_pacing_rate * 8 / 1000000, (unsigned long long)(i.tcpi_rwnd_limited - o.tcpi_rwnd_limited) / 1000, (unsigned long long)(i.tcpi_sndbuf_limited - o.tcpi_sndbuf_limited) / 1000, (unsigned long long)(i.tcpi_busy_time - o.tcpi_busy_time) / 1000, i.tcpi_ca_state, i.tcpi_reordering);
		fflush(stdout); o = i; t = n;
	}
}
