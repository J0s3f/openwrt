# settings for all scripts; every script changes to this directory first
SSHO="-b 192.168.1.11 -o ConnectTimeout=8 -o BatchMode=yes -o PreferredAuthentications=none -o UserKnownHostsFile=known_hosts -o LogLevel=ERROR"
DISTRO=${DISTRO:-Ubuntu-24.04}		# WSL distribution with the build tree
OPENWRT=${OPENWRT:-/home/user/openwrt}	# built OpenWrt tree with the pull request, path inside WSL
export ESP_PORT=${ESP_PORT:-COM6}	# ESP32 with esp32/listener
wslp() { local p=$(cygpath -m "$(cd "$1"; pwd)"); echo "/mnt/$(echo "${p%%:*}" | tr A-Z a-z)${p#*:}"; }
# inwsl ARGS < script : runs a script in WSL with OPENWRT and TESTS (this directory) set, for at most T seconds
inwsl() { MSYS_NO_PATHCONV=1 timeout ${T:-300} wsl.exe -d $DISTRO -- env OPENWRT="$OPENWRT" TESTS="$(wslp .)" bash -s -- "$@"; }
