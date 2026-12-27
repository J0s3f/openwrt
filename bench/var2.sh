# var2.sh "DIRS ..." CHANNEL [BW] : TCP from the router (down/up), forwarded (down/up) and idle CPU for each build
cd "$(dirname "$0")/.."; . bench/fw.sh
idle() { echo 'a=$(head -1 /proc/stat); sleep 5; b=$(head -1 /proc/stat); echo "$a $b" | awk "{n=NF/2;s=0;for(i=2;i<=n;i++){d[i]=\$(i+n)-\$i;s+=d[i]} printf \"%d\",100*d[5]/s}"' | timeout 12 bash router.sh; }
prepare() { echo 'insmod /tmp/txlen.ko maxmtu=2048 2>/dev/null; swconfig dev switch0 set max_length 2; pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; timeout 10 bash router.sh < bench/nat.sh >/dev/null; }
m() { (sleep 1.5; idle > bench/idle.tmp) & o=$("$@" 2>&1 | grep -oE '[0-9.]+ Mbit' | tr -dc '0-9.'); wait; echo -n "${o:--} ($(cat bench/idle.tmp)%) "; }
for v in $1; do [ "$v" = "$L" ] || { prepare; bash bench/load_driver.sh bench/$v > bench/load.out 2>&1; }; L=$v; chan own $2 ${3:-20}; prepare; con || { echo "$v no connection"; continue; }
echo -n "$(date +%T) $v k$2 | Router down "; m python speed.py 192.168.77.109 7 down; echo -n "up "; m python speed.py 192.168.77.109 7 up; echo -n "| NAT down "; m python bench/forward.py 7 down; echo -n "up "; m python bench/forward.py 7 up; echo; done
