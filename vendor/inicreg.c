/* SPDX-License-Identifier: GPL-2.0-or-later */
// inicreg IF TARGET-MAC IOCTL(hex) ARG... : private requests to the vendor firmware, prints the answers
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <unistd.h>
#include <poll.h>
#include <endian.h>
#include <arpa/inet.h>
#include <net/if.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <linux/if_packet.h>
#define MAGIC 0x18142880u
struct racfg { uint32_t magic; uint16_t type,id,len,seq,dev_id,dev_type,cmd_seq,flags; int32_t status; uint32_t rsvd[2]; uint8_t data[]; } __attribute__((packed));
struct frame { uint8_t dst[6],src[6]; uint16_t proto; struct racfg h; } __attribute__((packed));
int main(int c,char **v){
 uint8_t b[2048]; struct frame *f=(void*)b; struct ifreq r={0}; struct sockaddr_ll a={.sll_family=AF_PACKET,.sll_protocol=htons(0xffff)};
 if(c<5) return 2;
 int s=socket(AF_PACKET,SOCK_RAW,htons(0xffff)); strncpy(r.ifr_name,v[1],15); a.sll_ifindex=if_nametoindex(v[1]); bind(s,(void*)&a,sizeof a); ioctl(s,SIOCGIFHWADDR,&r);
 uint8_t d[6]; sscanf(v[2],"%2hhx:%2hhx:%2hhx:%2hhx:%2hhx:%2hhx",d,d+1,d+2,d+3,d+4,d+5); unsigned id=strtoul(v[3],0,16);
 for(int i=4;i<c;i++){ int ok=0;
  for(int t=0;t<3&&!ok;t++){ size_t n=strlen(v[i]),end=4+((n+1)&~1ul); uint16_t l=htole16(n); static uint16_t cs=0x4000;
   memset(b,0,sizeof b); memcpy(f->dst,d,6); memcpy(f->src,r.ifr_hwaddr.sa_data,6); f->proto=htons(0xffff); f->h.magic=htole32(MAGIC);
   f->h.type=htole16(7); f->h.id=htole16(id); f->h.len=htole16(end+2); f->h.cmd_seq=htole16(++cs); f->h.dev_type=htole16(1); memcpy(f->h.data,&l,2); memcpy(f->h.data+4,v[i],n);
   size_t tl=sizeof(*f)+end+2; if(tl<60)tl=60; send(s,b,tl,0);
   struct pollfd p={s,POLLIN,0};
   int done=0;
   while(!done&&poll(&p,1,300)>0){ struct sockaddr_ll fr; socklen_t fl=sizeof fr; int m=recvfrom(s,b,sizeof b,0,(void*)&fr,&fl); int ty,k;
    if(m<(int)sizeof *f||fr.sll_pkttype==PACKET_OUTGOING) continue;
    ty=le16toh(f->h.type); if(ty<0x8006||ty>0x8008||le16toh(f->h.id)!=id||le16toh(f->h.cmd_seq)!=cs) continue;
    k=le16toh(f->h.len); if(k>m-(int)sizeof *f) k=m-sizeof *f;
    ok=1; if(ty==0x8008){ done=1; if(f->h.status) printf("<status %d>",(int)le32toh(f->h.status)); continue; }
    if(ty==0x8006) for(int j=0;j<k;j++) if((f->h.data[j]>31&&f->h.data[j]<127)||f->h.data[j]=='\n') putchar(f->h.data[j]); } }
  puts(ok?"":" no answer"); }
}
