# load.sh down|up N [SEC] : throughput (counted by the router), free CPU and packets/s, all measured on the router
cd "$(dirname "$0")/.."; S=${3:-6}
for i in $(seq $2); do
(timeout 40 python -P speed.py 192.168.77.109 $((S+7)) $1 > bench/idle.txt 2>&1 &); sleep 2
cat <<X | timeout 30 bash router.sh
D=\$(iw dev | awk '/Interface/{i=\$2} /N65U-O/{print i}' | head -1)
st(){ iw dev \$D station dump | awk '/tx packets/{a=\$3}/rx packets/{b=\$3}/tx retries/{c=\$3}/tx bytes/{d=\$3}/rx bytes/{e=\$3}END{printf "%s %s %s %s %s ", a,b,c,d,e}'; awk '/^cpu /{printf "%s %s %s ", \$5, \$8, \$2+\$3+\$4+\$5+\$6+\$7+\$8}' /proc/stat; cut -d' ' -f1 /proc/uptime | tr '\\n' ' '; awk '/10100000.eth/{print \$2}' /proc/interrupts; }
A=\$(st); sleep $S; B=\$(st)
echo \$A \$B | awk '{t=\$19-\$9; dt=\$18-\$8; printf "$1 Mbit/s tx %.1f rx %.1f  free %d%% sirq %d%%  tx/s %d rx/s %d wdh/s %d irq/s %d\n", (\$14-\$4)*8/t/1e6, (\$15-\$5)*8/t/1e6, (\$16-\$6)*100/dt, (\$17-\$7)*100/dt, (\$11-\$1)/t, (\$12-\$2)/t, (\$13-\$3)/t, (\$20-\$10)/t}'
X
sleep 5; done
