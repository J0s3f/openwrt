# prof5.sh nu|nd|up|down : like prof4, with exact modules
cd "$(dirname "$0")/.."; bash bench/prof4.sh $1 > bench/prof5.tmp; head -30 bench/prof5.tmp | cut -c1-260
bash bench/prof/eval.sh modules
