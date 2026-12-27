# all saved configurations of the review, each twice; runs on the router with copies in /tmp
S=/tmp/vt/script; rm -rf /tmp/vt; mkdir -p /tmp/vt/c
sed -e 's#/dev/kmsg#/tmp/vt/log#' /tmp/05_radio_vlan > $S
W='config switch
	option name switch0
	option reset 1
	option enable_vlan 1
'
v() { printf "config switch_vlan\n\toption device '%s'\n\toption vlan '%s'\n%s\toption ports '%s'\n" "$1" "$2" "${4:+	option vid '$4'
}" "$3"; }
base="$W$(v switch0 1 '1 2 3 4 6t')
$(v switch0 2 '0 6t')
"
bad=0
t() { # name, config, expected exit code, expected number of vlan 31 sections, warning yes/no
	for run in 1 2; do
		[ $run = 1 ] && printf '%s\n' "$2" > /tmp/vt/c/network; before=$(md5sum < /tmp/vt/c/network)
		rm -rf /tmp/vt/s; mkdir /tmp/vt/s; : > /tmp/vt/log
		( uci() { [ -n "$FAIL" ] && [ "$1 $2" = "-q $FAIL" ] && return 1; command uci -c /tmp/vt/c -t /tmp/vt/s "$@"; }
		  UCI_CONFIG_DIR=/tmp/vt/c; . $S ); rc=$?
		n=$(grep -c "option vlan '31'" /tmp/vt/c/network); w=$([ -s /tmp/vt/log ] && echo yes || echo no); after=$(md5sum < /tmp/vt/c/network)
		r=ok; [ $rc = $3 ] && [ $n = $4 ] && [ $w = $5 ] || { r=WRONG; bad=$((bad+1)); }
		[ $run = 2 ] && [ "$before" != "$after" ] && { r="WRONG, second run changed it"; bad=$((bad+1)); }
		echo "$r | $1 | run $run | exit $rc, $n sections, warning $w, staged $(cat /tmp/vt/s/* 2>/dev/null | wc -l)"
	done
}
t "no VLAN 31" "$base" 0 1 no
grep -A3 "vlan '31'" /tmp/vt/c/network
t "guest VLAN 3" "$base$(v switch0 3 '2 6t')" 0 1 no
t "31 with 7 6t" "$base$(v switch0 31 '7 6t')" 0 1 no
t "31 with 6t 7" "$base$(v switch0 31 '6t  7')" 0 1 no
t "31 with 2 6t" "$base$(v switch0 31 '2 6t')" 0 1 yes
t "31 with 7" "$base$(v switch0 31 '7')" 0 1 yes
t "31 with 7t 6t" "$base$(v switch0 31 '7t 6t')" 0 1 yes
t "31 with 7 6" "$base$(v switch0 31 '7 6')" 0 1 yes
t "31 with 7 3 6t" "$base$(v switch0 31 '7 3 6t')" 0 1 yes
t "31 with 7 6t on switch1 only" "$base$(v switch1 31 '7 6t')" 0 2 no
t "index 4 with vid 31" "$base$(v switch0 4 '7 6t' 31)" 0 0 yes
t "port 7 untagged in 4" "$base$(v switch0 4 '7 3 6t')" 0 0 yes
t "port 7 in 4, then 31" "$base$(v switch0 4 '7t 3')
$(v switch0 31 '7 6t')" 0 1 yes
t "31, then port 7 in 4" "$base$(v switch0 31 '7 6t')
$(v switch0 4 '7t 3')" 0 1 no
P="
config switch_port
	option device switch0
	option port 7
	option pvid"
t "port 7 in 4, pvid 31 set" "$base$(v switch0 4 '7t 3')
$(v switch0 31 '7 6t')$P 31" 0 1 no
t "31 fine, pvid 1 set" "$base$(v switch0 31 '7 6t')$P 1" 0 1 yes
t "31 twice, last one wrong" "$base$(v switch0 31 '7 6t')
$(v switch0 31 '2 6t')" 0 2 yes
t "31 without ports" "$base
config switch_vlan
	option device switch0
	option vlan 31" 0 2 no
for f in add set commit; do FAIL=$f; t "uci $f fails" "$base" 1 0 yes; done; FAIL=
t "unreadable configuration" "config 'x" 1 0 yes
[ $bad = 0 ] && echo "ALL OK" || echo "$bad WRONG"
echo "real configuration: $(uci show network | md5sum | cut -c1-8), staged $(uci changes | grep -c .)"
for f in set commit; do printf '%s\n' "$base" > /tmp/vt/c/network; rm -rf /tmp/vt/s; mkdir /tmp/vt/s
( uci() { [ "$1 $2" = "-q $f" ] && return 1; command uci -c /tmp/vt/c -t /tmp/vt/s "$@"; }; UCI_CONFIG_DIR=/tmp/vt/c; . $S )
uci -c /tmp/vt/c -t /tmp/vt/s commit; echo "after a failed $f and the commit of the boot script: $(grep -c switch_vlan /tmp/vt/c/network) VLANs (2 expected), $(grep -c "'31'" /tmp/vt/c/network) with 31"; done
