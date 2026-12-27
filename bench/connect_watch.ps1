# connect_watch.ps1 SEC : address and answer of the router every second after the connection
param([int]$n=25)
$p=New-Object Net.NetworkInformation.Ping
for($i=0;$i -lt $n;$i++){ $a=(Get-NetIPAddress -InterfaceAlias WiFi -AddressFamily IPv4 -ErrorAction SilentlyContinue | % { "$($_.IPAddress)/$($_.AddressState)" }) -join ','
 try{ $r=$p.Send('192.168.77.1',700); $s="$($r.Status) $($r.RoundtripTime)" }catch{ $s='errors' }
 "{0:HH:mm:ss} {1} {2}" -f (Get-Date),$a,$s; Start-Sleep -Milliseconds 400 }
