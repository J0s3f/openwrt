/* SPDX-License-Identifier: GPL-2.0-or-later */
/* udpb IP SECONDS [SIZE] : sends UDP as fast as the socket takes it */
#include <arpa/inet.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/socket.h>
#include <time.h>
int main(int c, char **v)
{
	static char b[2000]; struct sockaddr_in a = { .sin_family = AF_INET, .sin_port = htons(5999) };
	int s = socket(AF_INET, SOCK_DGRAM, 0), l = c > 3 ? atoi(v[3]) : 1472, i; unsigned long n = 0; time_t t = time(0) + atoi(v[2]);
	inet_pton(AF_INET, v[1], &a.sin_addr); connect(s, (void *)&a, sizeof(a));
	while (time(0) < t) for (i = 0; i < 64; i++) if (send(s, b, l, 0) > 0) n++;
	printf("sent %lu\n", n);
}
