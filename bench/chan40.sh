# chan40.sh "CHANNELS" BW : delay of the client, throughput and CPU load of the running own firmware
cd "$(dirname "$0")/.."; . bench/fw.sh; export ATLEAST=6
for c in $1; do chan own $c $2; echo 'pgrep udpt >/dev/null || (/tmp/fw/udpt >/dev/null 2>&1 </dev/null &); pgrep tput >/dev/null || (/tmp/fw/tput >/dev/null 2>&1 </dev/null &)' | timeout 8 bash router.sh; con; is_fw own || continue
echo "== $(date +%T) channel $c HT$2 $(timeout 15 python -P bench/delay.py 3 | grep -oE 'there median [0-9.]+')"; bash bench/load.sh down 1; bash bench/load.sh up 1; done
