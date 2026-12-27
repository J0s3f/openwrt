/* SPDX-License-Identifier: GPL-2.0-or-later */
// rxlisten IFACE SEC LAPTOPMAC: per second, frames received by this radio: laptop, acks, neighbours (count, mean and strongest level)
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <time.h>
#include <poll.h>
#include <sys/socket.h>
#include <net/if.h>
#include <netpacket/packet.h>
#include <arpa/inet.h>
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec/1e9;}
int main(int c,char**v){int s=socket(AF_PACKET,SOCK_RAW,htons(3));struct sockaddr_ll a={.sll_family=AF_PACKET,.sll_protocol=htons(3),.sll_ifindex=if_nametoindex(v[1])};
 if(!a.sll_ifindex||bind(s,(void*)&a,sizeof a))return perror("bind"),1;int n=atoi(v[2]),r=4<<20;setsockopt(s,SOL_SOCKET,SO_RCVBUF,&r,sizeof r);uint8_t m[6];
 sscanf(v[3],"%hhx:%hhx:%hhx:%hhx:%hhx:%hhx",m,m+1,m+2,m+3,m+4,m+5);double e=now();int k=0;
 while(k<n){long lc=0,ls=0,ac=0,as=0,bc=0,bs=0,bm=-128,tx=0,oc=0;e+=1;
  for(;;){double d=e-now();if(d<=0)break;struct pollfd p={s,POLLIN,0};if(poll(&p,1,(int)(d*1000)+1)<=0)continue;uint8_t b[4096];struct sockaddr_ll f;socklen_t fl=sizeof f;int l=recvfrom(s,b,sizeof b,0,(void*)&f,&fl);if(l<20)continue;
   int hl=b[2]|b[3]<<8;uint32_t pr;memcpy(&pr,b+4,4);int o=8;uint32_t q=pr;while(q&0x80000000u){memcpy(&q,b+o,4);o+=4;}
   int sig=0,have=0;if(pr&1){o=(o+7)&~7;o+=8;}if(pr&2)o++;if(pr&4)o++;if(pr&8){o=(o+1)&~1;o+=4;}if(pr&16)o+=2;if(pr&32){sig=(int8_t)b[o];have=1;}
   if(!have||(pr&(1<<15))){tx++;continue;}uint8_t*h=b+hl;int fc=h[0],len=l-hl;if(len<10)continue;
   if(fc==0xd4){ac++;as+=sig;continue;}if(len<16)continue;
   if(!memcmp(h+10,m,6)){lc++;ls+=sig;continue;}
   if(fc==0x80){bc++;bs+=sig;if(sig>bm)bm=sig;}else oc++;}
  printf("%d laptop %ld@%ld ack %ld@%ld neighbour-beacons %ld@%ld max %ld other %ld txstatus %ld\n",k++,lc,lc?ls/lc:0,ac,ac?as/ac:0,bc,bc?bs/bc:0,bc?bm:0,oc,tx);fflush(stdout);}
 return 0;}
