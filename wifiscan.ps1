# starts a Wi-Fi scan and lists the networks with this name
param([string]$Name='RT-N65U')
Add-Type @'
using System;using System.Runtime.InteropServices;
public static class W{[DllImport("wlanapi.dll")]public static extern int WlanOpenHandle(uint v,IntPtr r,out uint n,out IntPtr h);
[DllImport("wlanapi.dll")]public static extern int WlanEnumInterfaces(IntPtr h,IntPtr r,out IntPtr l);
[DllImport("wlanapi.dll")]public static extern int WlanScan(IntPtr h,ref Guid g,IntPtr s,IntPtr i,IntPtr r);}
'@
$n=0;$h=[IntPtr]::Zero;$l=[IntPtr]::Zero
[void][W]::WlanOpenHandle(2,[IntPtr]::Zero,[ref]$n,[ref]$h);[void][W]::WlanEnumInterfaces($h,[IntPtr]::Zero,[ref]$l)
$g=[Runtime.InteropServices.Marshal]::PtrToStructure([IntPtr]($l.ToInt64()+8),[type][Guid])
"Scan: " + [W]::WlanScan($h,[ref]$g,[IntPtr]::Zero,[IntPtr]::Zero,[IntPtr]::Zero); Start-Sleep 5
netsh wlan show networks mode=bssid | Select-String $Name -Context 0,9 | ForEach-Object { $_.ToString() }
