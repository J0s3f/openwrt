# connect_owe.ps1 : connect to the test network with OWE
for($i=0;$i -lt 6;$i++){ if((netsh wlan show interfaces) -match 'SSID +: N65U-OWE-Test'){break}
 .\wifiscan.ps1 N65U-OWE-Test | Out-Null; netsh wlan connect name=N65U-OWE-Test interface=WiFi | Out-Null; Start-Sleep 4 }
"attempts $i"
for($i=0;$i -lt 12;$i++){ $a=(Get-NetIPAddress -InterfaceAlias WiFi -AddressFamily IPv4 -ErrorAction SilentlyContinue).IPAddress; if($a -like '192.168.77.*'){break}; Start-Sleep 1 }
"$a"
