/* SPDX-License-Identifier: GPL-2.0-or-later */
/* test server: port 5001 sends, 5002 receives, UDP 5003 echoes */
#include <arpa/inet.h>
#include <signal.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>
static int lst(int type, int port)
{
	struct sockaddr_in a = { .sin_family = AF_INET, .sin_port = htons(port) };
	int one = 1, s = socket(AF_INET, type, 0);
	setsockopt(s, SOL_SOCKET, SO_REUSEADDR, &one, sizeof(one));
	if (bind(s, (void *)&a, sizeof(a))) _exit(1);
	if (type == SOCK_STREAM) listen(s, 8);
	return s;
}
int main(void)
{
	static char b[65536]; int p, s, c; ssize_t n;
	signal(SIGPIPE, SIG_IGN); signal(SIGCHLD, SIG_IGN);
	for (p = 5001; p < 5003; p++)
		if (!fork()) for (s = lst(SOCK_STREAM, p);;) {
			c = accept(s, 0, 0);
			if (!fork()) { close(s); if (p == 5001) while (send(c, b, sizeof(b), 0) > 0); else while (recv(c, b, sizeof(b), 0) > 0); _exit(0); }
			close(c);
		}
	for (s = lst(SOCK_DGRAM, 5003);;) { struct sockaddr_in a; socklen_t l = sizeof(a); n = recvfrom(s, b, sizeof(b), 0, (void *)&a, &l); if (n > 0) sendto(s, b, n, 0, (void *)&a, l); }
}
