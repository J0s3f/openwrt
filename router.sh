#!/bin/bash
# run a command (stdin) on the router; a fresh OpenWrt without a password
exec ssh -T -b 192.168.1.11 -o ConnectTimeout=8 -o BatchMode=yes -o PreferredAuthentications=none -o StrictHostKeyChecking=yes -o UserKnownHostsFile="$(dirname "$0")/known_hosts" -o LogLevel=ERROR root@192.168.1.1 'sh -s'
