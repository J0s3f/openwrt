# rssi.ps1 : signal at the client, once a second
param([int]$n=24)
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class W {
 [DllImport("wlanapi.dll")] static extern int WlanOpenHandle(uint v, IntPtr r, out uint n, out IntPtr h);
 [DllImport("wlanapi.dll")] static extern int WlanEnumInterfaces(IntPtr h, IntPtr r, out IntPtr l);
 [DllImport("wlanapi.dll")] static extern int WlanQueryInterface(IntPtr h, ref Guid g, int op, IntPtr r, out int s, out IntPtr d, IntPtr t);
 static IntPtr h; static Guid g;
 public static void Init(){ uint n; WlanOpenHandle(2,IntPtr.Zero,out n,out h); IntPtr l; WlanEnumInterfaces(h,IntPtr.Zero,out l); g=(Guid)Marshal.PtrToStructure(new IntPtr(l.ToInt64()+8),typeof(Guid)); }
 public static int Rssi(){ int s; IntPtr d; int e=WlanQueryInterface(h,ref g,0x10000102,IntPtr.Zero,out s,out d,IntPtr.Zero); return e!=0?e:Marshal.ReadInt32(d); }
}
'@
[W]::Init(); $o=@(); for($i=0;$i -lt $n;$i++){ $o+=[W]::Rssi(); Start-Sleep -Milliseconds 500 }; $o -join ' '
