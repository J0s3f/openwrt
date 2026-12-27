/* SPDX-License-Identifier: GPL-2.0-or-later */
/* udpq IP SECONDS SIZE KBIT : UDP in all four access categories, KBIT each */
#include <arpa/inet.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec/1e9;}
int main(int c,char **v){
	static char b[2000]; static const int tos[4]={0x60,0xa0,0,0x48}; int s[4],i,l=atoi(v[3]); unsigned long n[4]={0};
	double iv=l*8/(atof(v[4])*1000),t0,e; struct sockaddr_in a={.sin_family=AF_INET,.sin_port=htons(5999)};
	inet_pton(AF_INET,v[1],&a.sin_addr);
	for(i=0;i<4;i++){s[i]=socket(AF_INET,SOCK_DGRAM,0);setsockopt(s[i],IPPROTO_IP,IP_TOS,&tos[i],4);connect(s[i],(void*)&a,sizeof a);}
	for(t0=now(),e=t0+atof(v[2]);now()<e;){double k=(now()-t0)/iv;int d=0;for(i=0;i<4;i++)if(n[i]<k){send(s[i],b,l,MSG_DONTWAIT);n[i]++;d=1;}if(!d)usleep(1000);}
	printf("sent %lu each\n",n[0]);return 0;}
