# Test of 05_radio_vlan with saved configurations, each one twice. Runs on the
# router (busybox ash, real uci) with copies in /tmp/vt, the live configuration
# is not touched:
#	sh vlantest.sh /tmp/05_radio_vlan
# host.sh runs the same file with the root file system of the image. There,
# EFFECT is a program that shows what swconfig and the switch driver make of it.
SCRIPT=${1:-/tmp/05_radio_vlan}
[ -s "$SCRIPT" ] || { echo "no script $SCRIPT"; exit 2; }
live() { uci show network | md5sum; uci changes | md5sum; md5sum /etc/config/network; }
live=$(live 2>&1)

V=/tmp/vt; rm -rf $V; mkdir -p $V/c $V/cwd
sed -e "s#> /dev/kmsg#>> $V/log#" "$SCRIPT" > $V/script
# a value like '*' must not become the names of these files
touch $V/cwd/7 $V/cwd/6t
cd $V/cwd

T='	'
NL='
'
TAIL="$NL${NL}config switch_vlan$NL${T}option device 'switch0'$NL${T}option vlan '31'$NL${T}option ports '7 6t'"

o() { printf "\toption %s '%s'\n" "$1" "$2"; }
sw() { # name, enable_vlan: a section "switch"
	printf '\nconfig switch\n'; [ -z "$1" ] || o name "$1"; o reset 1; [ -z "$2" ] || o enable_vlan "$2"
}
v() { # device, vlan, ports, vid
	printf '\nconfig switch_vlan\n'
	[ -z "$1" ] || o device "$1"; [ -z "$2" ] || o vlan "$2"; [ -z "$3" ] || o ports "$3"; [ -z "$4" ] || o vid "$4"
}
p() { # port, pvid, device
	printf '\nconfig switch_port\n'; o device "${3:-switch0}"; o port "$1"; o pvid "$2"
}
vlans="$(v switch0 1 '1 2 3 4 6t')$NL$(v switch0 2 '0 6t')$NL"
base="$(sw switch0 1)$NL$vlans"
# as config_generate writes it for this board, host.sh compares it
fresh="
config interface 'loopback'
	option device 'lo'
	option proto 'static'
	list ipaddr '127.0.0.1/8'

config globals 'globals'
	option packet_steering '1'

config device
	option name 'br-lan'
	option type 'bridge'
	list ports 'eth0.1'

config interface 'lan'
	option device 'br-lan'
	option proto 'static'
	list ipaddr '192.168.1.1/24'
	option ip6assign '60'

config switch
	option name 'switch0'
	option reset '1'
	option enable_vlan '1'

config switch_vlan
	option device 'switch0'
	option vlan '1'
	option ports '1 2 3 4 6t'

config switch_vlan
	option device 'switch0'
	option vlan '2'
	option ports '0 6t'
"
[ "$2" = fresh ] && { printf '%s\n' "$fresh"; exit; }

U="-c $V/c -t $V/s"
bad=0; all=0
run() { # one run of the script, sets rc, msgs, after and result
	rm -rf $V/s; mkdir $V/s; : > $V/log
	( uci() { [ -n "$FAIL" ] && [ "$1 $2" = "-q $FAIL" ] && return 1; command uci $U "$@"; }
	  UCI_CONFIG_DIR=$V/c; . $V/script ) 2> $V/err; rc=$?
	msgs=$(wc -l < $V/log)
	# what /etc/init.d/boot does next
	command uci $U commit 2> /dev/null
	after="$(command uci $U export network 2>&1)"
	case "$rc $msgs" in
	"0 0") [ "$after" = "$before" ] && result=nothing || result=CHANGED
		[ "$after" = "$before$TAIL" ] && result=add ;;
	"0 1") result=warn; [ "$after" = "$before" ] || result="warn+CHANGED" ;;
	"1 1") result=error; [ "$after" = "$before" ] || result="error+CHANGED" ;;
	*) result="exit $rc, $msgs messages" ;;
	esac
	[ -s $V/err ] && result="$result, stderr: $(cat $V/err)"
}
effect() { [ -z "$EFFECT" ] || $EFFECT $V/c "$1"; }
t() { # name, expected result of the first run, configuration
	all=$((all+1))
	if [ "$3" = - ]; then rm -f $V/c/network; else printf '%s\n' "$3" > $V/c/network; fi
	before="$(command uci $U export network 2>&1)"
	was=$(effect verdict); others=$(effect others)
	run; first=$result; log=$(cat $V/log)
	is=$(effect verdict)
	r=ok; [ "$first" = "$2" ] || r=WRONG
	if [ -n "$EFFECT" ]; then
		case "$first" in add|nothing) case "$is" in works*) ;; *) r=WRONG ;; esac ;; esac
		[ "$others" = "$(effect others)" ] || r=WRONG
	fi
	before="$after"; run; second=$result
	case "$first" in add|nothing) want=nothing ;; *) want=$first ;; esac
	[ "$second" = "$want" ] || r=WRONG
	[ $r = ok ] || bad=$((bad+1))
	echo "$r | $1 | $2 | $first, $second${EFFECT:+ | $was | $is}"
	[ -z "$SHOWLOG" ] || [ -z "$log" ] || echo "	$log"
}

echo "| case | expected | first, second run${EFFECT:+ | switch before | switch after}"
echo "--- free: add it"
t "fresh configuration" add "$fresh"
t "no VLAN 31" add "$base"
t "guest VLAN 3" add "$base$(v switch0 3 '2 6t')"
t "enable_vlan missing (default 1)" add "$(sw switch0)$NL$vlans"
t "switch by section name" add "config switch 'switch0'$NL${T}option enable_vlan 1$NL$vlans"
t "VLAN 131 and 13" add "$base$(v switch0 131 '2 6t')$NL$(v switch0 13 '3 6t')"
t "VLAN 7 and 17, PVID 7 for port 2" add "$base$(v switch0 7 '2 6t')$NL$(v switch0 17 '3 6t')$NL$(p 2 7)"
t "enable_vlan4k 1 and VLAN 100" add "$(sw switch0 1)$NL$(o enable_vlan4k 1)$NL$vlans$(v switch0 100 '2 6t')"
t "lists and * in other sections" add "$base${NL}config interface 'x'$NL${T}list dns '*'$NL${T}list dns 7$NL${T}option vlan 31"
t "PVID 1 for port 1, 131 for port 2" add "$base$(p 1 1)$NL$(p 2 131)"
t "PVID 31 for port 7, no VLAN 31" add "$base$(p 7 31)"
t "31 without ports" add "$base$(v switch0 31)"
t "31 without device" add "$base$(v '' 31 '2 6t')"
t "ports 7 6t without vlan, vid 31" add "$base$(v switch0 '' '7 6t' 31)"
t "half section of an earlier error" add "$base${NL}config switch_vlan"
echo "--- already right: nothing"
t "31 with 7 6t" nothing "$base$(v switch0 31 '7 6t')"
t "31 with 6t 7, two spaces" nothing "$base$(v switch0 31 '6t  7')"
t "31 with 7<TAB>6t" nothing "$base$(v switch0 31 "7${T}6t")"
t "31 with 7<newline>6t" nothing "$base$(v switch0 31 " 7${NL}6t ")"
t "31 in a named section" nothing "$base${NL}config switch_vlan 'radio'$NL$(o device switch0)$NL$(o vlan 31)$NL$(o ports '7 6t')"
t "31 twice, both right" nothing "$base$(v switch0 31 '7 6t')$NL$(v switch0 31 '6t 7')"
t "31 with option disabled 1" nothing "$base$(v switch0 31 '7 6t')$NL$(o disabled 1)"
t "31 and PVID 31 for port 7" nothing "$base$(v switch0 31 '7 6t')$(p 7 31)"
echo "--- conflict: warning"
t "31 with 2 6t" warn "$base$(v switch0 31 '2 6t')"
t "31 with 7" warn "$base$(v switch0 31 '7')"
t "31 with 7t 6t" warn "$base$(v switch0 31 '7t 6t')"
t "31 with 7 6" warn "$base$(v switch0 31 '7 6')"
t "31 with 7 3 6t" warn "$base$(v switch0 31 '7 3 6t')"
t "31 with 2 6t and option disabled 1" warn "$base$(v switch0 31 '2 6t')$NL$(o disabled 1)"
t "31 twice, last one wrong" warn "$base$(v switch0 31 '7 6t')$NL$(v switch0 31 '2 6t')"
t "31 twice, first one wrong" warn "$base$(v switch0 31 '2 6t')$NL$(v switch0 31 '7 6t')"
t "31 with *" warn "$base$(v switch0 31 '*')"
t "31 with -n 7 6t" warn "$base$(v switch0 31 '-n 7 6t')"
t "31 with 7 6t<CR>" warn "$base$(v switch0 31 "$(printf '7 6t\r')")"
t "31 with ports as list" warn "$base$(v switch0 31)$NL${T}list ports 7$NL${T}list ports 6t"
t "31 as list" warn "$base$(v switch0 '' '7 6t')$NL${T}list vlan 31"
t "index 4 with vid 31" warn "$base$(v switch0 4 '7 6t' 31)"
t "port 7 in 4" warn "$base$(v switch0 4 '7 3 6t')"
t "port 7t in 4" warn "$base$(v switch0 4 '3 7t')"
t "port 7 in 4, 7<TAB>6t" warn "$base$(v switch0 4 "7${T}6t")"
t "port 7 in 4, 07 6t" warn "$base$(v switch0 4 '07 6t')"
t "port 7 in 4, 6t 007tt" warn "$base$(v switch0 4 '6t 007tt')"
t "port 7 in 4, then 31" warn "$base$(v switch0 4 '7t 3')$NL$(v switch0 31 '7 6t')"
t "31, then port 7 in 4" warn "$base$(v switch0 31 '7 6t')$NL$(v switch0 4 '7t 3')"
t "port 7 in 4 and 31, PVID 31 set" warn "$base$(v switch0 4 '7t 3')$NL$(v switch0 31 '7 6t')$NL$(p 7 31)"
t "31 right, PVID 1 for port 7" warn "$base$(v switch0 31 '7 6t')$(p 7 1)"
t "31 right, PVID 0x1f for port 7" warn "$base$(v switch0 31 '7 6t')$(p 7 0x1f)"
t "31 right, PVID 1 for port 07" warn "$base$(v switch0 31 '7 6t')$(p 07 1)"
t "PVID 2 for port 0x7" warn "$base$(p 0x7 2)"
t "PVID 31 for port 2" warn "$base$(p 2 31)"
t "PVID +31 for port 2" warn "$base$(p 2 +31)"
t "0x1f with 2 6t" warn "$base$(v switch0 0x1f '2 6t')"
t "0x1f with 7 6t" warn "$base$(v switch0 0x1f '7 6t')"
t "037 with 2 6t" warn "$base$(v switch0 037 '2 6t')"
t "+31 with 2 6t" warn "$base$(v switch0 +31 '2 6t')"
t "<space>31 with 2 6t" warn "$base$(v switch0 ' 31' '2 6t')"
t "04 with 2 6t (no conflict, but not understood)" warn "$base$(v switch0 04 '2 6t')"
t "vlan abc" warn "$base$(v switch0 abc '7 6t')"
t "31 with 7 6t for switch1 only" warn "$base$(v switch1 31 '7 6t')"
t "31 with 2 6t, other name of the switch" warn "$base$(v rtl8367rb 31 '2 6t')"
echo "--- no switch or no VLANs: warning"
t "no switch section" warn "$vlans"
t "no switch section, 31 right" warn "$vlans$(v switch0 31 '7 6t')"
t "switch1 only" warn "$(sw switch1 1)$NL$vlans"
t "switch section without name" warn "$(sw '' 1)$NL$vlans"
t "name as list" warn "$(sw '' 1)$NL${T}list name switch0$NL$vlans"
t "empty configuration" warn ""
for e in 0 off false no on true ' 0' 0x1; do
	t "enable_vlan '$e'" warn "$(sw switch0 "$e")$NL$vlans"
done
t "enable_vlan 0, 31 right" warn "$(sw switch0 0)$NL$vlans$(v switch0 31 '7 6t')"
t "switch0 twice, 0 and 1" warn "$(sw switch0 0)$NL$base"
echo "--- errors: message, exit 1, no half section"
for f in add set commit; do FAIL=$f; t "uci $f fails" error "$base"; done; FAIL=
t "unreadable configuration" error "config 'x"
t "damaged after the switch sections" error "$base${NL}config interface 'x"
t "damaged, 31 right" error "$base$(v switch0 31 '7 6t')$NL${NL}option"
t "no configuration" error -

cd /; rm -rf $V
echo "$all cases, $bad wrong"
[ "$live" = "$(live 2>&1)" ] && echo "live configuration not changed" || { echo "LIVE CONFIGURATION CHANGED"; bad=1; }
[ $bad = 0 ]
