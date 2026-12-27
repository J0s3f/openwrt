# programs that run on the router: make CROSS=.../mipsel-openwrt-linux-musl- [PROTO=.../rt3352-radio/src]
CROSS ?= mipsel-openwrt-linux-musl-
PROTO ?= $(OPENWRT)/package/firmware/rt3352-radio/src
B = ../bin
P = tput udpq udpb udpt tcpi bcast rxlisten ethsniff inicctl
all: $(P:%=$(B)/%) $(B)/inicd $(B)/inicreg
$(B)/%: %.c
	@mkdir -p $(B)
	$(CROSS)gcc -O2 -s -w -I$(PROTO) -o $@ $<
$(B)/inicd: ../vendor/inicd.c
	$(CROSS)gcc -O2 -s -Wall -Wextra -o $@ $<
$(B)/inicreg: ../vendor/inicreg.c
	$(CROSS)gcc -O2 -s -w -o $@ $<
clean:
	rm -f $(P:%=$(B)/%) $(B)/inicd $(B)/inicreg
