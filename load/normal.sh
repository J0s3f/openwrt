# normal.sh NAME IFACE: 60 s of ordinary downlink load (UDP, 32 Mbit/s offered, automatic rate); disconnects seen by the laptop
cd "$(dirname "$0")/.."; . bench/fw.sh
( powershell.exe -NoProfile -Command '$t=Get-Date; while(((Get-Date)-$t).TotalSeconds -lt 75){ $s=(netsh wlan show interfaces | Out-String); $r=if($s -match "Empfangsrate[^:]*:\s*([\d\.,]+)"){$matches[1]}else{"-off"}; $g=if($s -match "Signal\s*:\s*(\d+)"){$matches[1]}else{"-"}; "{0:N0}:{1}/{2}" -f ((Get-Date)-$t).TotalSeconds,$g,$r; Start-Sleep -Milliseconds 900 }' | tr -d '\r' > load/no-$1.txt ) &
sleep 4; echo "R0=\$(cat /sys/class/net/$2/statistics/tx_packets); logger MARK-$1; /tmp/fw/udpq 192.168.77.109 60 1000 8000; logread | sed -n '/MARK-$1/,\$p' | grep -E 'missing ACKs|: associated|DISCONNECTED' | cut -d' ' -f4,8-20" | timeout 100 bash router.sh; wait
echo "laptop (signal %/receive rate): $(tr '\n' ' ' < load/no-$1.txt)"
