# sae-test.ps1 : makes a random key only for the test networks N65U-T2 (2.4 GHz) and N65U-T5 (5 GHz).
# It goes to the router (sections wtest and wtest5) and into four Windows Wi-Fi profiles. It is never shown.
# The profiles are for all users of the PC, so that the test also runs with a locked screen.
# The network of a running measurement is not changed, the script can be started at any time.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$z = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'
$k = -join (1..24 | ForEach-Object { $z[[System.Security.Cryptography.RandomNumberGenerator]::GetInt32($z.Length)] })
$c = @"
for s in wtest wtest5; do uci set wireless.`$s.key='$k'; done
uci commit wireless
echo Router done
"@ -replace "`r", ''
$c | ssh -T -b 192.168.1.11 -o ConnectTimeout=8 -o BatchMode=yes -o PreferredAuthentications=none -o StrictHostKeyChecking=yes -o "UserKnownHostsFile=known_hosts" -o LogLevel=ERROR root@192.168.1.1 'tr -d "\r" | sh -s'
if ($LASTEXITCODE) { throw "router does not answer" }
foreach ($p in @('N65U-T2','WPA3SAE'),@('N65U-T2','WPA2PSK'),@('N65U-T5','WPA3SAE'),@('N65U-T5','WPA2PSK')) {
  $n = "$($p[0])-$($p[1])"; $h = -join ([Text.Encoding]::ASCII.GetBytes($p[0]) | ForEach-Object { $_.ToString('X2') })
  $f = Join-Path $env:TEMP "$n.xml"
  @"
<?xml version="1.0"?>
<WLANProfile xmlns="http://www.microsoft.com/networking/WLAN/profile/v1">
<name>$n</name><SSIDConfig><SSID><hex>$h</hex><name>$($p[0])</name></SSID></SSIDConfig>
<connectionType>ESS</connectionType><connectionMode>manual</connectionMode>
<MSM><security><authEncryption><authentication>$($p[1])</authentication><encryption>AES</encryption><useOneX>false</useOneX></authEncryption>
<sharedKey><keyType>passPhrase</keyType><protected>false</protected><keyMaterial>$k</keyMaterial></sharedKey></security></MSM>
</WLANProfile>
"@ | Set-Content $f -Encoding utf8
  netsh wlan delete profile name="$n" interface=WiFi | Out-Null
  try { netsh wlan add profile filename="$f" user=all interface=WiFi | Out-Null; if ($LASTEXITCODE) { "Profil $n FEHLER" } else { "Profil $n created" } } finally { Remove-Item $f }
}
'Done.'
