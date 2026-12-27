# monitor_short.sh NAME ... : monitor.sh, short output
cd "$(dirname "$0")/.."; bash load/monitor.sh "$@" > /dev/null; tr -d '\r' < load/monitor-$1.txt | awk '/^T /{s=$2} /^[0-9]+ laptop/{split($7,a,"@");split($5,b,"@");split($3,c,"@");printf "%s:%s/%s/%s/%s ",$1,$7,b[1],c[1],$NF} /CAL vco/{match($0,/[0-9]+\.[0-9]+/);v=v sprintf("%.1f ",substr($0,RSTART,RLENGTH)-s)} END{print "\nvco cal at",v}'
