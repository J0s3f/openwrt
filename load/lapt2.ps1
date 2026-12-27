# lapt2.ps1 : the same with receive rate and state of the connection
param([int]$sec=30)
$n=(Get-NetAdapter -Physical | Where-Object { $_.PhysicalMediaType -match '802.11' -or $_.MediaType -match '802.11' } | Select-Object -First 1).Name
$t=Get-Date; $l=-1; $i=0
while(((Get-Date)-$t).TotalSeconds -lt $sec){ $o=(netsh wlan show interfaces) -join "`n"
 $r=if($o -match 'R[Ss][Ss][Ii] +: (-?\d+)'){$Matches[1]}else{'-'}; $m=if($o -match '(Empfangsrate|Receive rate)[^:]*: ([\d.,]+)'){$Matches[2]}else{'-'}; $c=if($o -match 'SSID +: N65U-OPEN'){''}else{'off'}
 $p=(Get-NetAdapterStatistics -Name $n -ErrorAction SilentlyContinue).ReceivedUnicastPackets; $d=if($l -ge 0){$p-$l}else{0}; $l=$p
 "{0}:{1}p@{2}/{3}{4}" -f [int]((Get-Date)-$t).TotalSeconds,$d,$r,$m,$c; $i++; while(((Get-Date)-$t).TotalSeconds -lt $i){Start-Sleep -Milliseconds 40} }
