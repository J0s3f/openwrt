# series.sh : several sets of registers against the normal ones, with ab.sh
IP=192.168.77.109; export SEC=7; O66="B27=00 B66=30 B27=20 B66=38"; N66="B27=00 B66=30 B27=20 B66=30"
OB="B69=12 B73=13 B106=05"; NB="B69=1c B73=10 B106=1d"; OS="M1334=80606 M1338=0"; NS="M1334=0 M1338=30"
OR="R31=50 R24=8b"; NR="R31=80 R24=00"
t() { echo "## $1"; bash radio/ab.sh $IP 4 "$2" "$3" "$4"; }
t "RFCSR31+24" "$OR" "$NR" "R31 R24"; t "RFCSR back, TX_SW_CFG" "$OR $OS" "$NS" "M1334 M1338 R31 R24"
t "R66 both chains" "$OS $O66" "$N66" "B27 B66 M1334"; t "BBP69/73/106" "$O66 $OB" "$NB" "B69 B73 B106 B66"
t "all together" "$OR $OS $O66 $OB" "$NR $NS $N66 $NB VCO" "R31 R24 M1334 B66 B69"
t "end: vendor again" "$OR $OS $O66 $OB" "$OR $OS $O66 $OB" "R31 R24 M1334 M1338 B27 B66 B69 B73 B106" | head -2; echo END
