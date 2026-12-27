# (re)connect to the open test network; waits up to 25 s
for($i=0;$i -lt 5;$i++){ if((netsh wlan show interfaces) -match 'SSID +: N65U-OWE-Five'){break}
 .\wifiscan.ps1 N65U-OWE-Five | Out-Null; netsh wlan connect name=N65U-OWE-Five interface=WiFi | Out-Null; Start-Sleep 3 }
for($i=0;$i -lt 8;$i++){ $a=(Get-NetIPAddress -InterfaceAlias WiFi -AddressFamily IPv4 -ErrorAction SilentlyContinue).IPAddress; if($a -like '192.168.77.*'){break}; Start-Sleep 1 }
"$a"
