# connect the PC to the test network
netsh wlan disconnect interface=WiFi | Out-Null
.\wifiscan.ps1 N65U-OWE | Select-String SSID
netsh wlan connect name=N65U-OWE-Test interface=WiFi; Start-Sleep 8
netsh wlan show interfaces | Select-String 'Status|State|SSID|Auth|Verschl|Cipher|rate|Signal|Funktyp|Radio type|Kanal|Channel'
Get-NetIPAddress -InterfaceAlias WiFi -AddressFamily IPv4 | % IPAddress
ping -n 5 -S ((Get-NetIPAddress -InterfaceAlias WiFi -AddressFamily IPv4)[0].IPAddress) 192.168.77.1 | Select-String TTL
