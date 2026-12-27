# many_rounds.sh : 4 rounds per width, in turns, with forwarding
cd "$(dirname "$0")/.."; export ATLEAST=6 NEWDRV=bench/fin7; B="1,2,3,4 5,6,7,8 9,10,11,12,13"
START= bash bench/s40.sh 40 "$B $B" "vendor own" bench/x40a.txt
START= bash bench/s40.sh 20 "$B $B" "own vendor" bench/x20a.txt
START= bash bench/s40.sh 40 "$B $B" "own vendor" bench/x40b.txt
START= bash bench/s40.sh 20 "$B $B" "vendor own" bench/x20b.txt
