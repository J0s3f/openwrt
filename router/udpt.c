/* SPDX-License-Identifier: GPL-2.0-or-later */
/* UDP port 5006: returns each datagram with the time it was here */
#include <arpa/inet.h>
#include <stdint.h>
#include <string.h>
#include <sys/socket.h>
#include <time.h>
int main(void)
{
	struct sockaddr_in a = { .sin_family = AF_INET, .sin_port = htons(5006) }; int s = socket(AF_INET, SOCK_DGRAM, 0); char b[64]; struct timespec t;
	bind(s, (void *)&a, sizeof(a));
	for (;;) { socklen_t l = sizeof(a); long n = recvfrom(s, b, 8, 0, (void *)&a, &l); if (n < 8) continue; clock_gettime(CLOCK_MONOTONIC, &t); uint64_t u = t.tv_sec * 1000000ull + t.tv_nsec / 1000; memcpy(b + 8, &u, 8); sendto(s, b, 16, 0, (void *)&a, l); }
}
