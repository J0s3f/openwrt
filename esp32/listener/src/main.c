// passive listener: W CHAN SEC MAC(AP, first 5 bytes count) MAC(CLIENT): one line per second with frames and mean level
#include <stdio.h>
#include <string.h>
#include "freertos/FreeRTOS.h"
#include "freertos/task.h"
#include "esp_wifi.h"
#include "esp_event.h"
#include "esp_mac.h"
#include "nvs_flash.h"
#include "driver/usb_serial_jtag.h"
#include "driver/usb_serial_jtag_vfs.h"
static uint8_t mA[6], mC[6];
enum { BCN, APD, APACK, CL, OTH, NK };
static volatile int n[NK], r[NK];
static void rx(void *b, wifi_promiscuous_pkt_type_t t)
{
	const wifi_promiscuous_pkt_t *p = b; const uint8_t *h = p->payload; int ty = h[0] >> 2 & 3, st = h[0] >> 4, k = OTH;
	if (t == WIFI_PKT_MISC) return;
	if (ty == 1 && (st == 12 || st == 13)) { if (!memcmp(h + 4, mC, 6)) k = APACK; else if (!memcmp(h + 4, mA, 5)) k = CL; }
	else if (!memcmp(h + 10, mA, 5)) k = ty == 0 && st == 8 ? BCN : ty == 1 ? APACK : APD;
	else if (!memcmp(h + 10, mC, 6)) k = CL;
	n[k]++; r[k] += p->rx_ctrl.rssi;
}
static bool mac(const char *s, uint8_t *m) { unsigned v[6]; if (sscanf(s, "%x:%x:%x:%x:%x:%x", v, v + 1, v + 2, v + 3, v + 4, v + 5) != 6) return false; for (int i = 0; i < 6; i++) m[i] = v[i]; return true; }
static void watch(int ch, int sec)
{
	wifi_promiscuous_filter_t f = { .filter_mask = WIFI_PROMIS_FILTER_MASK_ALL }, c = { .filter_mask = WIFI_PROMIS_CTRL_FILTER_MASK_ALL };
	esp_wifi_set_promiscuous_filter(&f); esp_wifi_set_promiscuous_ctrl_filter(&c); esp_wifi_set_promiscuous_rx_cb(rx); esp_wifi_set_promiscuous(true); esp_wifi_set_channel(ch, WIFI_SECOND_CHAN_NONE);
	TickType_t w = xTaskGetTickCount(); memset((void *)n, 0, sizeof n); memset((void *)r, 0, sizeof r);
	for (int s = 0; s < sec; s++) {
		vTaskDelayUntil(&w, pdMS_TO_TICKS(1000)); int a[NK], b[NK];
		for (int i = 0; i < NK; i++) { a[i] = n[i]; b[i] = r[i]; n[i] = r[i] = 0; }
		printf("%d", s); for (int i = 0; i < NK; i++) printf(" %d@%d", a[i], a[i] ? b[i] / a[i] : 0); printf("\n");
	}
	esp_wifi_set_promiscuous(false);
}
void app_main(void)
{
	usb_serial_jtag_driver_config_t uc = { .tx_buffer_size = 4096, .rx_buffer_size = 512 }; usb_serial_jtag_driver_install(&uc); usb_serial_jtag_vfs_use_driver();
	setvbuf(stdin, NULL, _IONBF, 0); if (nvs_flash_init()) { nvs_flash_erase(); nvs_flash_init(); }
	esp_event_loop_create_default(); wifi_init_config_t wc = WIFI_INIT_CONFIG_DEFAULT(); wc.nvs_enable = 0; ESP_ERROR_CHECK(esp_wifi_init(&wc));
	esp_wifi_set_mode(WIFI_MODE_NULL); esp_wifi_start(); printf("LISTENER ready\n"); char l[120]; int k = 0;
	for (;;) {
		int c = getchar(); if (c == EOF) { vTaskDelay(10); continue; }
		if (c != '\n' && c != '\r') { if (k < 118) l[k++] = c; continue; }
		if (!k) continue;
		l[k] = 0; k = 0; int a, b; char s1[24], s2[24];
		if (sscanf(l, "W %d %d %23s %23s", &a, &b, s1, s2) == 4 && mac(s1, mA) && mac(s2, mC)) watch(a, b); else printf("LISTENER ready\n");
		printf("DONE\n");
	}
}
