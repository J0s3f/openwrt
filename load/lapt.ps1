# lapt.ps1 -sec N : packets and level at the client, once a second
param([int]$sec=30)
$t=Get-Date
while(((Get-Date)-$t).TotalSeconds -lt $sec){ $o=(netsh wlan show interfaces) -join "`n"
 $s=if($o -match 'Signal +: (\d+)'){$Matches[1]}else{'-'}; $r=if($o -match 'R[Ss][Ss][Ii] +: (-?\d+)'){$Matches[1]}else{'-'}; $c=$o -match 'SSID +: N65U-OPEN'
 "{0:HH:mm:ss} {1,5:N1} on={2} signal={3} rssi={4}" -f (Get-Date),((Get-Date)-$t).TotalSeconds,$c,$s,$r; Start-Sleep -Milliseconds 700 }
