# Uses the window of a dialog2207 program as a person does, with the mouse and the keyboard.
param([string]$program, [int]$activities, [bool]$withBox)
Add-Type @'
using System; using System.Text; using System.Runtime.InteropServices;
public class W {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  public delegate bool EnumProc(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr h, int id);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, StringBuilder l, uint f, uint t, out IntPtr r);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  public static string Text(IntPtr h) { var s = new StringBuilder(300); IntPtr r; SendMessageTimeout(h, 0x000D, (IntPtr)300, s, 2, 5000, out r); return s.ToString(); }
  public static IntPtr[] Windows(uint pid) { var a = new System.Collections.Generic.List<IntPtr>(); EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); var c = new StringBuilder(99); GetClassName(h, c, 99); if (p == pid && IsWindowVisible(h) && c.ToString() == "#32770") a.Add(h); return true; }, IntPtr.Zero); return a.ToArray(); }
}
'@
$z = [UIntPtr]::Zero
function Press($x, $y) { [void][W]::SetCursorPos($x, $y); Start-Sleep -m 60; [W]::mouse_event(2, 0, 0, 0, $z); Start-Sleep -m 60; [W]::mouse_event(4, 0, 0, 0, $z); Start-Sleep -m 700 }
function Item($h, $id) { $r = New-Object W+RECT; [void][W]::GetWindowRect([W]::GetDlgItem($h, $id), [ref]$r); $r }
function Center($r) { Press ([int](($r.L + $r.R) / 2)) ([int](($r.T + $r.B) / 2)) }
Set-Content nul.txt ""
$p = Start-Process rexx -ArgumentList "$program $activities" -NoNewWindow -PassThru -RedirectStandardOutput o.txt -RedirectStandardError e.txt -RedirectStandardInput nul.txt
$null = $p.Handle
Start-Sleep 4
$w = [W]::Windows($p.Id)
if ($w.Count -eq 0) { Write-Output "$program ${activities}: no window"; Get-Content o.txt, e.txt; if (!$p.HasExited) { $p.Kill() }; exit 0 }
$h = $w[0]; [void][W]::SetForegroundWindow($h); Start-Sleep -m 500
$front = [W]::GetForegroundWindow() -eq $h
# type
Center (Item $h 103)
foreach ($k in 'HELLO'.ToCharArray()) { [W]::keybd_event([byte]$k, 0, 0, $z); [W]::keybd_event([byte]$k, 0, 2, $z); Start-Sleep -m 150 }
Start-Sleep -m 500
$typed = [W]::Text([W]::GetDlgItem($h, 103))
# drag by the title bar, slowly
$r = New-Object W+RECT; [void][W]::GetWindowRect($h, [ref]$r); $r2 = New-Object W+RECT
[void][W]::SetCursorPos($r.L + 90, $r.T + 14); Start-Sleep -m 100; [W]::mouse_event(2, 0, 0, 0, $z); Start-Sleep -m 100
foreach ($i in 1..20) { [void][W]::SetCursorPos($r.L + 90 + 5 * $i, $r.T + 14 + 3 * $i); Start-Sleep -m 40 }
[W]::mouse_event(4, 0, 0, 0, $z); Start-Sleep -m 700
[void][W]::GetWindowRect($h, [ref]$r2)
# the message box, and whether the numbers go on behind it
$opened = '-'; $goes = '-'; $gone = '-'; $again = '-'
if ($withBox) {
  Center (Item $h 105); $box = @([W]::Windows($p.Id) | Where-Object { $_ -ne $h }); $opened = $box.Count
  $t1 = [W]::Text([W]::GetDlgItem($h, 101)); Start-Sleep 1; $t2 = [W]::Text([W]::GetDlgItem($h, 101)); $goes = $t1 -ne $t2
  if ($box.Count) { $rb = New-Object W+RECT; [void][W]::GetWindowRect($box[0], [ref]$rb); [void][W]::SetForegroundWindow($box[0]); Start-Sleep -m 300; [W]::keybd_event(13, 0, 0, $z); [W]::keybd_event(13, 0, 2, $z); Start-Sleep 3 }
  $gone = @([W]::Windows($p.Id) | Where-Object { $_ -ne $h }).Count -eq 0
  $t1 = [W]::Text([W]::GetDlgItem($h, 101)); Start-Sleep 2; $t2 = [W]::Text([W]::GetDlgItem($h, 101)); $again = $t1 -ne $t2
}
$last = [W]::Text([W]::GetDlgItem($h, 101)); $long = [W]::Text([W]::GetDlgItem($h, 102))
$sw = [Diagnostics.Stopwatch]::StartNew()
Center (Item $h 2)
$ended = $p.WaitForExit(15000); $sw.Stop()
if (!$ended) { $p.Kill() }
Write-Output "$program $activities box ${withBox}: front=$front typed='$typed' moved=$($r2.L - $r.L),$($r2.T - $r.T) box=$opened goes_on=$goes box_closed=$gone goes_on_after=$again ended=$ended in $([int]$sw.Elapsed.TotalSeconds) s | $last | $long | $(((Get-Content o.txt, e.txt -Raw) -join ' ') -replace '\s+', ' ')"
