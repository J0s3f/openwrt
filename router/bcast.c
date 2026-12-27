/* SPDX-License-Identifier: GPL-2.0-or-later */
// bcast IFACE SEC SIZE KBIT: raw broadcast frames (EtherType 0x88b6, local experiments)
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <time.h>
#include <net/if.h>
#include <sys/socket.h>
#include <sys/ioctl.h>
#include <netpacket/packet.h>
#include <arpa/inet.h>
int main(int c,char**v){int s=socket(AF_PACKET,SOCK_RAW,0),z=atoi(v[3]);struct ifreq r={0};strncpy(r.ifr_name,v[1],15);if(ioctl(s,SIOCGIFHWADDR,&r))return perror(v[1]),1;
 struct sockaddr_ll a={.sll_family=AF_PACKET,.sll_ifindex=if_nametoindex(v[1]),.sll_halen=6};memset(a.sll_addr,255,6);char b[1600]={0};memset(b,255,6);memcpy(b+6,r.ifr_hwaddr.sa_data,6);b[12]=(char)0x88;b[13]=(char)0xb6;
 long gap=(long)(z*8000000LL/atoi(v[4])),n=0,e=0;struct timespec t,w;clock_gettime(CLOCK_MONOTONIC,&t);w=t;t.tv_sec+=atoi(v[2]);
 while(w.tv_sec<t.tv_sec||(w.tv_sec==t.tv_sec&&w.tv_nsec<t.tv_nsec)){if(sendto(s,b,z,0,(void*)&a,sizeof a)<0)e++;else n++;w.tv_nsec+=gap;while(w.tv_nsec>=1000000000L){w.tv_nsec-=1000000000L;w.tv_sec++;}clock_nanosleep(CLOCK_MONOTONIC,TIMER_ABSTIME,&w,0);}
 printf("sent %ld, errors %ld\n",n,e);return 0;}
