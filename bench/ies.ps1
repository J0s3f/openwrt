# ies.ps1 SSID : print the elements (IEs) of beacon/probe response of the test network
param([string]$Ssid='N65U-OPEN-Test')
Add-Type @"
using System;using System.Runtime.InteropServices;using System.Text;using System.Collections.Generic;
public static class W{
[DllImport("wlanapi")]static extern int WlanOpenHandle(uint v,IntPtr r,out uint n,out IntPtr h);
[DllImport("wlanapi")]static extern int WlanEnumInterfaces(IntPtr h,IntPtr r,out IntPtr l);
[DllImport("wlanapi")]static extern int WlanScan(IntPtr h,ref Guid g,IntPtr s,IntPtr i,IntPtr r);
[DllImport("wlanapi")]static extern int WlanGetNetworkBssList(IntPtr h,ref Guid g,IntPtr s,int t,bool e,IntPtr r,out IntPtr l);
[DllImport("wlanapi")]static extern int WlanCloseHandle(IntPtr h,IntPtr r);
public static string[] Go(string ssid){var o=new List<string>();uint n;IntPtr h,l;WlanOpenHandle(2,IntPtr.Zero,out n,out h);WlanEnumInterfaces(h,IntPtr.Zero,out l);
var g=(Guid)Marshal.PtrToStructure((IntPtr)(l.ToInt64()+8),typeof(Guid));WlanScan(h,ref g,IntPtr.Zero,IntPtr.Zero,IntPtr.Zero);System.Threading.Thread.Sleep(4500);
WlanGetNetworkBssList(h,ref g,IntPtr.Zero,1,false,IntPtr.Zero,out l);int c=Marshal.ReadInt32(l,4);long p=l.ToInt64()+8;
for(int i=0;i<c;i++,p+=360){int sl=Marshal.ReadInt32((IntPtr)p);var b=new byte[Math.Min(sl,32)];Marshal.Copy((IntPtr)(p+4),b,0,b.Length);if(Encoding.ASCII.GetString(b)!=ssid)continue;
var m=new byte[6];Marshal.Copy((IntPtr)(p+40),m,0,6);int off=Marshal.ReadInt32((IntPtr)(p+352)),len=Marshal.ReadInt32((IntPtr)(p+356));var d=new byte[len];Marshal.Copy((IntPtr)(p+off),d,0,len);
o.Add("BSSID "+BitConverter.ToString(m)+" cap "+Marshal.ReadInt16((IntPtr)(p+88)).ToString("x4"));for(int k=0;k+1<len;){int e=d[k],q=d[k+1];if(e!=0&&k+2+q<=len)o.Add("IE "+e+" "+BitConverter.ToString(d,k+2,q).Replace("-",""));k+=2+q;}}
WlanCloseHandle(h,IntPtr.Zero);return o.ToArray();}}
"@
[W]::Go($Ssid)
