// test only: C SSID = join (OWE), T SEC = TCP download, P SEC = TCP upload,
// U KBPS MS = UDP flood, S CHAN SEC MAC(AP) MAC(CLIENT) = listen, M = MAC
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "esp_wifi.h"
#include "esp_event.h"
#include "esp_timer.h"
#include "esp_mac.h"
#include "nvs_flash.h"
#include "lwip/sockets.h"
#if CONFIG_ESP_CONSOLE_USB_SERIAL_JTAG
#include "driver/usb_serial_jtag.h"
#include "driver/usb_serial_jtag_vfs.h"
#else
#include "driver/uart.h"
#include "driver/uart_vfs.h"
#endif
static volatile int up, disc, last_reason; static bool want; static char ip[20];
static void ev(void *a, esp_event_base_t b, int32_t id, void *d)
{
	if (b == WIFI_EVENT && id == WIFI_EVENT_STA_DISCONNECTED) {
		up = 0; disc++; last_reason = ((wifi_event_sta_disconnected_t *)d)->reason;
		printf("getrennt, Grund %d\n", last_reason); if (want) esp_wifi_connect();
	} else if (b == IP_EVENT && id == IP_EVENT_STA_GOT_IP) {
		esp_ip4addr_ntoa(&((ip_event_got_ip_t *)d)->ip_info.ip, ip, sizeof ip); up = 1; printf("connected, IP %s\n", ip);
	}
}
static int con(int port)
{
	int s = socket(AF_INET, SOCK_STREAM, 0); struct timeval tv = { 5, 0 };
	struct sockaddr_in a = { .sin_family = AF_INET, .sin_port = htons(port), .sin_addr.s_addr = inet_addr("192.168.77.1") };
	setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv); setsockopt(s, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof tv);
	if (connect(s, (void *)&a, sizeof a)) { printf("connect failed\n"); close(s); return -1; }
	return s;
}
/* gaps in ms between data arriving */
static const int lim[] = { 5, 20, 50, 100, 200, 500, 1000, 1 << 30 };
static int gaps[8]; static int64_t lastd, maxg;
static void gap(int64_t n) { int64_t g = (n - lastd) / 1000; int i = 0; if (g > maxg) maxg = g; while (g >= lim[i]) i++; gaps[i]++; lastd = n; }
static void pgap(void) { printf("pauses ms <5:%d <20:%d <50:%d <100:%d <200:%d <500:%d <1000:%d more:%d max %lld\n", gaps[0], gaps[1], gaps[2], gaps[3], gaps[4], gaps[5], gaps[6], gaps[7], maxg); }
static char buf[8192];
static void info(void) { wifi_ap_record_t r; if (!esp_wifi_sta_get_ap_info(&r)) printf("channel %d Signal %d dBm auth %d disconnects %d\n", r.primary, r.rssi, r.authmode, disc); }
static void tcp(int port, int sec)
{
	int s = con(port); int64_t t = esp_timer_get_time(), n = 0, x = t; if (s < 0) return;
	memset(gaps, 0, sizeof gaps); maxg = 0; lastd = t;
	while ((x = esp_timer_get_time()) - t < sec * 1000000LL) { int k = port == 5001 ? recv(s, buf, sizeof buf, 0) : send(s, buf, 5840, 0); if (k <= 0) { printf("Abbruch\n"); break; } n += k; gap(esp_timer_get_time()); }
	close(s); printf("%s %.1f Mbit/s; ", port == 5001 ? "Download" : "Upload", n * 8.0 / (x - t)); pgap(); info();
}
static void udp(int kb, int ms)
{
	int s = socket(AF_INET, SOCK_DGRAM, 0), n = 0, last = -1, tot = -1, r[4] = { 0 }; struct timeval tv = { 3, 0 }; int64_t t0 = 0, t1 = 0;
	struct sockaddr_in a = { .sin_family = AF_INET, .sin_port = htons(5003), .sin_addr.s_addr = inet_addr("192.168.77.1") };
	setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv); int l = snprintf(buf, 60, "1472 %d %d", ms, kb);
	memset(gaps, 0, sizeof gaps); maxg = 0; lastd = esp_timer_get_time(); sendto(s, buf, l, 0, (void *)&a, sizeof a);
	for (;;) {
		int k = recv(s, buf, sizeof buf, 0); if (k < 8) break;
		unsigned i; memcpy(&i, buf, 4); if (i == 0xffffffff) { memcpy(&tot, buf + 4, 4); break; }
		t1 = esp_timer_get_time(); if (!t0) t0 = lastd = t1;
		gap(t1); n++; int m = (int)i - last - 1; if (m > 0) r[m < 2 ? 0 : m < 8 ? 1 : m < 32 ? 2 : 3]++;
		if ((int)i > last) last = i;
	}
	close(s); printf("UDP %d kbit/s: sent %d received %d, %.1f Mbit/s, gaps 1:%d 2-7:%d 8-31:%d >=32:%d; ", kb, tot, n, t1 > t0 ? n * 1472 * 8.0 / (t1 - t0) : 0, r[0], r[1], r[2], r[3]); pgap(); info();
}
/* listener: 25 ms bins */
#define NB 2400
static struct bin { uint8_t bcn, apd, apr, apc, cld, clr, clc, oth; } *bins;
static uint8_t mA[6], mC[6]; static int64_t s0; static volatile bool son; static int rs[2], rn[2], qs[3][64], qn[3][64];
static inline void inc(uint8_t *p) { if (*p < 255) ++*p; }
static void sn(void *b, wifi_promiscuous_pkt_type_t t)
{
	const wifi_promiscuous_pkt_t *p = b; const uint8_t *h = p->payload; int i = (esp_timer_get_time() - s0) / 25000;
	if (!son || i < 0 || i >= NB || t == WIFI_PKT_MISC) return;
	struct bin *x = &bins[i]; int ty = h[0] >> 2 & 3, st = h[0] >> 4; bool rty = h[1] & 8, cts = ty == 1 && (st == 12 || st == 13);
	const uint8_t *ta = h + 10, *ra = h + 4; int q = -1;
	if (cts) q = !memcmp(ra, mA, 5) ? 2 : -1; else if (!memcmp(ta, mA, 5)) q = ty == 0 && st == 8 ? 0 : 1; else if (!memcmp(ta, mC, 6)) q = 2;
	if (q >= 0) { qs[q][i / 40] += p->rx_ctrl.rssi; qn[q][i / 40]++; }
	if (cts) { /* CTS and ACK name only the receiver: the peer has sent it */
		if (!memcmp(ra, mA, 5)) inc(&x->clc); else if (!memcmp(ra, mC, 6)) inc(&x->apc); else inc(&x->oth);
		return;
	}
	if (!memcmp(ta, mA, 5)) { rs[0] += p->rx_ctrl.rssi; rn[0]++; if (ty == 0 && st == 8) inc(&x->bcn); else if (ty == 1) inc(&x->apc); else { inc(&x->apd); if (rty) inc(&x->apr); } }
	else if (!memcmp(ta, mC, 6)) { rs[1] += p->rx_ctrl.rssi; rn[1]++; if (ty == 1) inc(&x->clc); else { inc(&x->cld); if (rty) inc(&x->clr); } }
	else inc(&x->oth);
}
/* L CHAN MS MAC(AP) MAC(CLIENT): log single frames between both */
#define LOGN 7500
static struct lg { uint32_t us; uint8_t fc0, fc1; int8_t rssi; uint8_t rate; uint16_t seq; uint8_t pop, src; } *lg; static volatile int ln;
static void lo(void *b, wifi_promiscuous_pkt_type_t t)
{
	const wifi_promiscuous_pkt_t *p = b; const uint8_t *h = p->payload; int ty = h[0] >> 2 & 3, st = h[0] >> 4, src; if (!son || ln >= LOGN || t == WIFI_PKT_MISC) return;
	const uint8_t *ta = h + 10, *ra = h + 4; struct lg *x = &lg[ln];
	if (ty == 1 && (st == 12 || st == 13)) { if (!memcmp(ra, mA, 5)) src = 1; else if (!memcmp(ra, mC, 6)) src = 0; else return; }
	else if (!memcmp(ta, mA, 5)) src = 0; else if (!memcmp(ta, mC, 6)) src = 1; else return;
	x->us = p->rx_ctrl.timestamp; x->fc0 = h[0]; x->fc1 = h[1]; x->rssi = p->rx_ctrl.rssi; x->rate = p->rx_ctrl.sig_mode ? 0x80 | p->rx_ctrl.mcs : p->rx_ctrl.rate; x->src = src; x->pop = 0; x->seq = 0;
	if (ty == 1 && st == 9) { x->seq = (h[18] | h[19] << 8) >> 4; for (int i = 0; i < 8; i++) x->pop += __builtin_popcount(h[20 + i]); }
	else if (ty == 1 && st == 8) x->seq = (h[18] | h[19] << 8) >> 4;
	else if (ty == 2 || ty == 0) x->seq = (h[22] | h[23] << 8) >> 4;
	ln++;
}
static void logf_(int ch, int ms)
{
	if (!lg)
		lg = malloc(LOGN * sizeof *lg);
	if (!lg) { printf("no memory\n"); return; }
	want = false; esp_wifi_disconnect(); vTaskDelay(20); ln = 0;
	wifi_promiscuous_filter_t f = { .filter_mask = WIFI_PROMIS_FILTER_MASK_ALL }, c = { .filter_mask = WIFI_PROMIS_CTRL_FILTER_MASK_ALL };
	esp_wifi_set_promiscuous_filter(&f); esp_wifi_set_promiscuous_ctrl_filter(&c); esp_wifi_set_promiscuous_rx_cb(lo); esp_wifi_set_promiscuous(true); esp_wifi_set_channel(ch, WIFI_SECOND_CHAN_NONE);
	son = true; printf("LOG start\n"); vTaskDelay(pdMS_TO_TICKS(ms)); son = false; esp_wifi_set_promiscuous(false);
	for (int i = 0; i < ln; i++) { struct lg *x = &lg[i]; printf("%lu %x %x %d %x %d %d %d\n", (unsigned long)x->us, x->fc0, x->fc1, x->rssi, x->rate, x->seq, x->pop, x->src); if (i % 32 == 31) vTaskDelay(1); }
}
static bool mac(const char *s, uint8_t *m) { unsigned v[6]; if (sscanf(s, "%x:%x:%x:%x:%x:%x", v, v + 1, v + 2, v + 3, v + 4, v + 5) != 6) return false; for (int i = 0; i < 6; i++) m[i] = v[i]; return true; }
static void sniff(int ch, int sec)
{
	want = false; esp_wifi_disconnect(); vTaskDelay(200); if (sec > 60) sec = 60;
	memset(bins, 0, NB * sizeof *bins); memset(qs, 0, sizeof qs); memset(qn, 0, sizeof qn); memset(rs, 0, 8); memset(rn, 0, 8);
	wifi_promiscuous_filter_t f = { .filter_mask = WIFI_PROMIS_FILTER_MASK_ALL }, c = { .filter_mask = WIFI_PROMIS_CTRL_FILTER_MASK_ALL };
	esp_wifi_set_promiscuous_filter(&f); esp_wifi_set_promiscuous_ctrl_filter(&c); esp_wifi_set_promiscuous_rx_cb(sn); esp_wifi_set_promiscuous(true); esp_wifi_set_channel(ch, WIFI_SECOND_CHAN_NONE);
	s0 = esp_timer_get_time(); son = true; printf("SNIFF start\n"); vTaskDelay(pdMS_TO_TICKS(sec * 1000)); son = false; esp_wifi_set_promiscuous(false);
	printf("Signal AP %d Client %d dBm\n#ms bcn apd apr apc cld clr clc oth\n", rn[0] ? rs[0] / rn[0] : 0, rn[1] ? rs[1] / rn[1] : 0);
	for (int i = 0; i < sec * 40; i++) { struct bin *x = &bins[i]; printf("%d %d %d %d %d %d %d %d %d\n", i * 25, x->bcn, x->apd, x->apr, x->apc, x->cld, x->clr, x->clc, x->oth); if (i % 16 == 15) vTaskDelay(5); }
	for (int i = 0; i < sec; i++) { printf("SIG %d", i); for (int q = 0; q < 3; q++) printf(" %d", qn[q][i] ? qs[q][i] / qn[q][i] : 0); printf("\n"); }
	printf("SNIFF end\n");
}
/* A CHAN BW(20|40) = open access point N65U-ESP-AP, own address 192.168.77.2 */
static esp_netif_t *apif;
static void ap(int ch, int bw)
{
	esp_netif_ip_info_t i = { .ip.addr = inet_addr("192.168.77.2"), .gw.addr = inet_addr("192.168.77.2"), .netmask.addr = inet_addr("255.255.255.0") };
	wifi_config_t w = { .ap = { .ssid = "N65U-ESP-AP", .ssid_len = 11, .channel = ch, .authmode = WIFI_AUTH_OPEN, .max_connection = 4, .beacon_interval = 100 } };
	want = false; esp_wifi_disconnect(); esp_wifi_stop(); if (!apif) apif = esp_netif_create_default_wifi_ap();
	esp_netif_dhcps_stop(apif); esp_netif_set_ip_info(apif, &i); esp_wifi_set_mode(WIFI_MODE_AP); esp_wifi_set_config(WIFI_IF_AP, &w);
	int e = esp_wifi_start(); int g = esp_wifi_set_bandwidth(WIFI_IF_AP, bw == 40 ? WIFI_BW_HT40 : WIFI_BW_HT20); esp_wifi_set_ps(WIFI_PS_NONE); esp_read_mac(mA, ESP_MAC_WIFI_SOFTAP);
	printf("AP %d %d " MACSTR "\n", e, g, MAC2STR(mA));
}
static void stas(void) { wifi_sta_list_t l; if (!esp_wifi_ap_get_sta_list(&l)) for (int i = 0; i < l.num; i++) printf("Client " MACSTR " %d dBm n%d\n", MAC2STR(l.sta[i].mac), l.sta[i].rssi, l.sta[i].phy_11n); }
void app_main(void)
{
#if CONFIG_ESP_CONSOLE_USB_SERIAL_JTAG
	usb_serial_jtag_driver_config_t uc = { .tx_buffer_size = 4096, .rx_buffer_size = 512 }; usb_serial_jtag_driver_install(&uc); usb_serial_jtag_vfs_use_driver();
#else
	uart_driver_install(UART_NUM_0, 512, 4096, 0, NULL, 0); uart_vfs_dev_use_driver(UART_NUM_0);
#endif
	setvbuf(stdin, NULL, _IONBF, 0); if (nvs_flash_init()) { nvs_flash_erase(); nvs_flash_init(); }
	bins = calloc(NB, sizeof *bins); esp_netif_init(); esp_event_loop_create_default(); esp_netif_create_default_wifi_sta();
	wifi_init_config_t wc = WIFI_INIT_CONFIG_DEFAULT(); wc.nvs_enable = 0; ESP_ERROR_CHECK(esp_wifi_init(&wc));
	esp_event_handler_register(WIFI_EVENT, ESP_EVENT_ANY_ID, ev, NULL); esp_event_handler_register(IP_EVENT, IP_EVENT_STA_GOT_IP, ev, NULL);
	esp_wifi_set_mode(WIFI_MODE_STA); esp_wifi_start(); esp_wifi_set_ps(WIFI_PS_NONE); uint8_t m[6]; esp_read_mac(m, ESP_MAC_WIFI_STA);
	printf("INICPROBE ready " MACSTR " %s\n", MAC2STR(m), CONFIG_IDF_TARGET);
	char l[120]; int n = 0;
	for (;;) {
		int c = getchar(); if (c == EOF) { vTaskDelay(10); continue; }
		if (c != '\n' && c != '\r') { if (n < 118) l[n++] = c; continue; }
		if (!n) continue;
		l[n] = 0; n = 0; int a, b; char s1[24], s2[24];
		if (l[0] == 'M') printf("INICPROBE ready " MACSTR " %s\n", MAC2STR(m), CONFIG_IDF_TARGET);
		else if (l[0] == 'C') {
			wifi_config_t w = { 0 }; strlcpy((char *)w.sta.ssid, l + 2, 32); w.sta.owe_enabled = 1; w.sta.pmf_cfg.capable = true; w.sta.scan_method = WIFI_ALL_CHANNEL_SCAN;
			esp_wifi_set_config(WIFI_IF_STA, &w); want = true; disc = 0; esp_wifi_connect(); for (a = 0; a < 200 && !up; a++) vTaskDelay(100);
			info(); printf(up ? "ok\n" : "not connected\n");
		}
		else if (sscanf(l, "A %d %d", &a, &b) == 2) ap(a, b);
		else if (l[0] == 'Q') stas();
		else if (sscanf(l, "T %d", &a) == 1) tcp(5001, a);
		else if (sscanf(l, "P %d", &a) == 1) tcp(5002, a);
		else if (sscanf(l, "U %d %d", &a, &b) == 2) udp(a, b);
		else if (sscanf(l, "S %d %d %23s %23s", &a, &b, s1, s2) == 4 && mac(s1, mA) && mac(s2, mC)) sniff(a, b);
		else if (sscanf(l, "L %d %d %23s %23s", &a, &b, s1, s2) == 4 && mac(s1, mA) && mac(s2, mC)) logf_(a, b);
		else printf("unbekannt\n");
		printf("DONE\n");
	}
}
