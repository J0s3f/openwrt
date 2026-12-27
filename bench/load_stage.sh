# load_stage.sh STAGE CHANNEL [BW]: load a build and prepare everything for the measurements
cd "$(dirname "$0")/.."; . bench/fw.sh
echo 'pgrep inicd >/dev/null && echo running' | timeout 8 bash router.sh | grep -q running && NEWDRV=bench/$1 own >/dev/null 2>&1
echo 'insmod /tmp/txlen.ko maxmtu=2048 2>/dev/null' | timeout 8 bash router.sh; bash bench/load_driver.sh bench/$1 > bench/load.out 2>&1; echo 'swconfig dev switch0 set max_length 2; pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; chan own $2 ${3:-20}; timeout 8 bash router.sh < bench/nat.sh >/dev/null; con && is_fw own && echo "$1 connected" || { echo "$1: client not connected"; tail -5 bench/load.out; }
