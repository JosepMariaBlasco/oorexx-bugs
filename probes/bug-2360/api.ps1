# What ReadFile answers for a message longer than the read, by both names (bug #2360)
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class K {
 [DllImport("kernel32.dll",SetLastError=true,CharSet=CharSet.Unicode)] public static extern IntPtr CreateFileW(string n,uint a,uint s,IntPtr p,uint d,uint f,IntPtr t);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool ReadFile(IntPtr h,byte[] b,uint n,out uint r,IntPtr o);
 [DllImport("kernel32.dll",SetLastError=true)] public static extern bool CloseHandle(IntPtr h);
 public static string Read(IntPtr h,int n,byte[] all,ref int pos) { var b=new byte[n]; uint r; bool ok=ReadFile(h,b,(uint)n,out r,IntPtr.Zero); int e=ok?0:Marshal.GetLastWin32Error(); Array.Copy(b,0,all,pos,Math.Min((int)r,all.Length-pos)); pos+=(int)r; return (ok?"ok":"err "+e)+" "+r; }
}
'@
function Case($machine, $mode, [int[]]$messages, [int]$length) {
  $name = "oorexx-2360-" + [guid]::NewGuid().ToString('N')
  $p = New-Object System.IO.Pipes.NamedPipeServerStream($name, 'InOut', 1, $mode, 'Asynchronous', 65536, 65536)
  $w = $p.WaitForConnectionAsync()
  $h = [K]::CreateFileW("\\$machine\pipe\$name", [uint32]2147483648, 3, [IntPtr]::Zero, 3, 0, [IntPtr]::Zero)
  if ($h -eq [IntPtr]-1) { Write-Output "$machine open failed $([Runtime.InteropServices.Marshal]::GetLastWin32Error())"; $p.Dispose(); return }
  $null = $w.Wait(5000)
  $total = ($messages | Measure-Object -Sum).Sum
  $sent = New-Object byte[] $total; (New-Object Random 1).NextBytes($sent)
  $got = New-Object byte[] ($total + 1); $pos = 0; $at = 0; $tasks = @()
  foreach ($m in $messages) { $tasks += $p.WriteAsync($sent, $at, $m); $at += $m }
  $out = @(); $n = 0
  while ($pos -lt $total -and $n -lt 400) { $r = [K]::Read($h, $length, $got, [ref]$pos); $n++; if ($out.Count -lt 4) { $out += $r }; if ($r -like 'err*' -and $r -notlike 'err 234*') { $out += "STOP $r"; break } }
  $same = $pos -eq $total; for ($i = 0; $same -and $i -lt $total; $i++) { if ($sent[$i] -ne $got[$i]) { $same = $false } }
  $p.Dispose(); $end = [K]::Read($h, 10, $got, [ref]$pos); $null = [K]::CloseHandle($h)
  Write-Output ("{0,-9} {1} [{2}] by {3}: {4} ; reads {5} same={6} end: {7}" -f $machine, $mode, ($messages -join ','), $length, ($out -join ' | '), $n, $same, $end)
}
foreach ($machine in '.', 'localhost') {
  Case $machine Message @(5003) 1000
  Case $machine Message @(5003) 4096
  foreach ($l in 4096, 65535, 65536, 65537, 100000, 199999, 200000, 300000) { Case $machine Message @(200000) $l }
  Case $machine Message @(5, 0, 7) 4096
  Case $machine Message @(5, 7) 4096
  Case $machine Byte @(5, 0, 7) 4096
  Case $machine Byte @(200000) 150000
}
