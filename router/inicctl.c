// SPDX-License-Identifier: GPL-2.0-or-later
// Talks to the radio firmware: inicctl IFACE hello | r ADDR [N] | w ADDR VAL | bench N | dump ADDR LEN FILE
#include <arpa/inet.h>
#include <net/if.h>
#include <linux/if_packet.h>
#include <poll.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>
#include "proto.h"
static int fd; static unsigned char mac[6]; static uint16_t seq;
static double now(void){struct timespec t;clock_gettime(CLOCK_MONOTONIC,&t);return t.tv_sec+t.tv_nsec/1e9;}
static int rx(unsigned char *b,int type,int ms){
	double e=now()+ms/1e3;
	for(;;){struct pollfd p={fd,POLLIN,0};int l=(e-now())*1000;if(l<0||poll(&p,1,l)<=0)return -1;
		int n=recv(fd,b,2000,0);if(n>=24&&b[14]==INIC_VERSION&&b[15]==type)return n;}
}
static int retries;
static int ops(uint32_t *o,int words,int n,uint32_t *out){
	unsigned char b[2000]={0};int t;
	memset(b,0xff,6);memcpy(b+6,mac,6);b[12]=0x88;b[13]=0xb5;b[14]=INIC_VERSION;b[15]=T_OPS;
	uint16_t h[4]={++seq,words*4,n,0};memcpy(b+16,h,8);memcpy(b+24,o,words*4);
	int len=24+words*4;if(len<60)len=60;
	for(t=0;t<10;t++){unsigned char r[2000];if(send(fd,b,len,0)<0)perror("send");
		int k;while((k=rx(r,T_OPS_REPLY,20))>0){uint16_t g[4];memcpy(g,r+16,8);if(g[0]!=seq)continue;
			memcpy(out,r+24,g[1]);if(g[3])fprintf(stderr,"status %d after %d operations\n",g[3],g[2]);return g[2];}
		retries++;}
	fprintf(stderr,"no answer\n");exit(2);
}
int main(int c,char **v){
	if(c<3)return 1;
	fd=socket(AF_PACKET,SOCK_RAW,htons(INIC_ETHERTYPE));
	struct sockaddr_ll s={.sll_family=AF_PACKET,.sll_protocol=htons(INIC_ETHERTYPE),.sll_ifindex=if_nametoindex(v[1])};
	struct ifreq q={0};strncpy(q.ifr_name,v[1],15);if(ioctl(fd,SIOCGIFHWADDR,&q)||bind(fd,(void*)&s,sizeof s)){perror(v[1]);return 1;}
	memcpy(mac,q.ifr_hwaddr.sa_data,6);seq=time(0)^getpid();
	uint32_t o[400],r[400];
	if(!strcmp(v[2],"hello")){unsigned char b[2000];if(rx(b,T_HELLO,3000)<0){puts("no hello");return 2;}
		uint32_t *w=(void*)(b+24);for(int i=0;i<HELLO_REGS;i++)printf("%2d %08x%s",i,w[i],i%6==5?"\n":"   ");return 0;}
	uint32_t a=c>3?strtoul(v[3],0,0):0;
	if(!strcmp(v[2],"r")){int n=c>4?atoi(v[4]):1;for(int i=0;i<n;i+=8){int k=n-i<8?n-i:8;for(int j=0;j<k;j++){o[2*j]=a+4*(i+j);o[2*j+1]=0;}
		k=ops(o,2*k,k,r);printf("%08x:",a+4*i);for(int j=0;j<k;j++)printf(" %08x",r[j]);puts("");}}
	else if(!strcmp(v[2],"w")){o[0]=a|OP_WRITE;o[1]=strtoul(v[4],0,0);ops(o,2,1,r);}
	else if(!strcmp(v[2],"bench")){double t=now();for(uint32_t i=0;i<a;i++){o[0]=0x10000000;o[1]=0;ops(o,2,1,r);}t=now()-t;printf("%u accesses, %.1f us per access, %d retries\n",a,t/a*1e6,retries);}
	else if(!strcmp(v[2],"dump")){uint32_t l=strtoul(v[4],0,0);FILE *f=fopen(v[5],"wb");for(uint32_t i=0;i<l;i+=512){for(int j=0;j<128;j++){o[2*j]=a+i+4*j;o[2*j+1]=0;}if(ops(o,256,128,r)!=128)return 3;fwrite(r,4,128,f);}fclose(f);}
	return 0;
}
