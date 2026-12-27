# runs on the router: port forwarding between Ethernet and the test network for forward.py
nft delete table ip wnat 2>/dev/null
nft -f - <<'N'
table ip wnat {
 chain pre { type nat hook prerouting priority -101; policy accept; ip daddr 192.168.77.1 tcp dport 6001-6002 dnat to 192.168.1.11; ip daddr 192.168.1.1 tcp dport 6003-6004 dnat to 192.168.77.109; }
 chain post { type nat hook postrouting priority 99; policy accept; ip daddr 192.168.1.11 tcp dport 6001-6002 masquerade; ip daddr 192.168.77.109 tcp dport 6003-6004 masquerade; }
}
N
nft insert rule inet fw4 forward tcp dport 6001-6004 accept comment \"wnat\"
nft insert rule inet fw4 forward tcp sport 6001-6004 accept comment \"wnatb\"
nft list table ip wnat | grep -c dnat; grep -c . /proc/net/nf_conntrack
