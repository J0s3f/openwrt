# var.sh "DIRS ..." CHANNEL [BW] : load each variant, measure 8 s down and 8 s up
cd "$(dirname "$0")/.."; . bench/fw.sh
for v in $1; do bash bench/load_driver.sh bench/$v > bench/load.out 2>&1; chan own $2 ${3:-20}; echo 'pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; measure $v $2 ${3:-20} 8; done
