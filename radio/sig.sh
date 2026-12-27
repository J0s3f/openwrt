# runs on the router: signal, gain and rate of the client for 32 s
M=/proc/inicmeas; D=$(iw dev | grep -B9 'ssid N65U-OWE-Test' | awk '/Interface/{i=$2} END{print i}')
b() { printf 'w 1018101c %x\n' $((0xb0000 | $1 << 8)) > $M; read x < $M; echo 'r 1018101c 1' > $M; read v < $M; printf '%02x' $((v & 255)); }
echo 'r 10181700 1' > $M; read x < $M
for i in $(seq 32); do
S=$(iw dev $D station dump | awk '/signal:/{s=$2$3$4} /last ack signal:/{a=$4} /tx failed/{f=$3} /tx retries/{r=$3} /tx bitrate/{t=$3} /rx bitrate/{x=$3} END{print s,"ack",a,"retries",r,"failed",f,"tx",t,"rx",x}')
echo 'r 10181700 1' > $M; read c < $M; echo 'r 10181700 1' > /dev/null
echo "$i $S crc $((c & 65535)) phy $(((c>>16)&65535)) R66 $(b 66) R49 $(b 49)"; sleep 1; done
