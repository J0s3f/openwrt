/* SPDX-License-Identifier: GPL-2.0-or-later */
// ethsniff IFACE SEC: frames by direction, source, destination, type and VLAN tag (kernel and in the frame)
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <time.h>
#include <poll.h>
#include <net/if.h>
#include <sys/socket.h>
#include <linux/if_packet.h>
#include <arpa/inet.h>
static struct e{uint8_t h[18];int dir,tci,n,len;}t[400];
int main(int c,char**v){int s=socket(AF_PACKET,SOCK_RAW,htons(3)),one=1,k=0;struct sockaddr_ll a={.sll_family=AF_PACKET,.sll_protocol=htons(3),.sll_ifindex=if_nametoindex(v[1])};bind(s,(void*)&a,sizeof a);setsockopt(s,SOL_PACKET,PACKET_AUXDATA,&one,sizeof one);time_t e=time(0)+atoi(v[2]);
 while(time(0)<e){struct pollfd p={s,POLLIN,0};if(poll(&p,1,200)<=0)continue;uint8_t b[2048];char cb[256];struct sockaddr_ll f;struct iovec io={b,sizeof b};struct msghdr m={.msg_name=&f,.msg_namelen=sizeof f,.msg_iov=&io,.msg_iovlen=1,.msg_control=cb,.msg_controllen=sizeof cb};int l=recvmsg(s,&m,0);if(l<14)continue;
  int tci=-1;for(struct cmsghdr*q=CMSG_FIRSTHDR(&m);q;q=CMSG_NXTHDR(&m,q))if(q->cmsg_type==PACKET_AUXDATA){struct tpacket_auxdata*x=(void*)CMSG_DATA(q);if(x->tp_status&TP_STATUS_VLAN_VALID)tci=x->tp_vlan_tci&4095;}
  int hl=b[12]==0x81&&!b[13]?18:14,d=f.sll_pkttype==PACKET_OUTGOING,i;for(i=0;i<k;i++)if(t[i].dir==d&&t[i].tci==tci&&!memcmp(t[i].h,b,hl))break;if(i==k){if(k==400)continue;k++;memcpy(t[i].h,b,hl);t[i].dir=d;t[i].tci=tci;t[i].len=l;}t[i].n++;}
 for(int i=0;i<k;i++){uint8_t*h=t[i].h;printf("%s vlan %d %02x:%02x:%02x:%02x:%02x:%02x > %02x:%02x:%02x:%02x:%02x:%02x type %02x%02x %02x%02x len %d n %d\n",t[i].dir?"out":"in ",t[i].tci,h[6],h[7],h[8],h[9],h[10],h[11],h[0],h[1],h[2],h[3],h[4],h[5],h[12],h[13],h[14],h[15],t[i].len,t[i].n);}return 0;}
