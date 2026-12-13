# drag.ps1 -- RFE #896 (ooDialog connectDropFiles), for CI.
# Starts dropdlg.rex in a mode, then drops files on it with a real OLE
# drag (DoDragDrop with CF_HDROP, as Explorer does), the mouse driven with
# SendInput.  A window that has WS_EX_ACCEPTFILES and no registered
# IDropTarget gets WM_DROPFILES.
# Run with Windows PowerShell (STA).
param(
  [Parameter(Mandatory)] [string] $Mode,
  [Parameter(Mandatory)] [string] $Rexx,
  [string] $OutDir = "."
)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Windows.Forms;
public static class Drop {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
  [DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr h, int id);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  public const int GWL_EXSTYLE = -20, WS_EX_ACCEPTFILES = 0x10;

  public static IntPtr Find(string title) { return FindWindow(null, title); }
  public static bool Accepts(IntPtr h) { return (GetWindowLong(h, GWL_EXSTYLE) & WS_EX_ACCEPTFILES) != 0; }

  public static POINT Center(IntPtr h, int id) {
    RECT r; GetWindowRect(GetDlgItem(h, id), out r);
    POINT p; p.X = (r.L + r.R) / 2; p.Y = (r.T + r.B) / 2; return p;
  }
  public static POINT Client(IntPtr h, int x, int y) {
    POINT p; p.X = x; p.Y = y; ClientToScreen(h, ref p); return p;
  }
  [StructLayout(LayoutKind.Sequential)] struct MOUSEINPUT { public int dx, dy; public uint data, flags, time; public IntPtr extra; }
  [StructLayout(LayoutKind.Sequential)] struct INPUT { public uint type; public MOUSEINPUT mi; }
  [DllImport("user32.dll")] static extern uint SendInput(uint n, INPUT[] i, int size);
  const uint MOVE = 1, LEFTDOWN = 2, LEFTUP = 4, ABSOLUTE = 0x8000;
  static void Mouse(uint flags, int x, int y) {
    var i = new INPUT[1];
    i[0].type = 0;
    i[0].mi.dx = (int)((x * 65535L) / (Screen.PrimaryScreen.Bounds.Width - 1));
    i[0].mi.dy = (int)((y * 65535L) / (Screen.PrimaryScreen.Bounds.Height - 1));
    i[0].mi.flags = flags | ABSOLUTE | MOVE;
    SendInput(1, i, Marshal.SizeOf(typeof(INPUT)));
  }
  // A real drag, as a user makes it: the left button goes down on a small
  // source window, whose MouseDown starts DoDragDrop with CF_HDROP; the mouse
  // then moves to p in steps and the button goes up there.
  public static string DropAt(POINT p, string[] files) {
    string result = "none";
    var f = new Form();
    f.FormBorderStyle = FormBorderStyle.None; f.TopMost = true; f.ShowInTaskbar = false;
    f.StartPosition = FormStartPosition.Manual; f.Location = new System.Drawing.Point(0, 0);
    f.Size = new System.Drawing.Size(60, 60);
    f.MouseDown += (s, e) => {
      var data = new DataObject(DataFormats.FileDrop, files);
      result = f.DoDragDrop(data, DragDropEffects.Copy | DragDropEffects.Link | DragDropEffects.Move).ToString();
      f.BeginInvoke(new Action(f.Close));
    };
    f.Shown += (s, e) => {
      var t = new System.Threading.Thread(() => {
        System.Threading.Thread.Sleep(300);
        Mouse(0, 30, 30);
        System.Threading.Thread.Sleep(100);
        Mouse(LEFTDOWN, 30, 30);
        System.Threading.Thread.Sleep(200);
        for (int k = 1; k <= 20; k++) {
          Mouse(0, 30 + (p.X - 30) * k / 20, 30 + (p.Y - 30) * k / 20);
          System.Threading.Thread.Sleep(30);
        }
        System.Threading.Thread.Sleep(300);
        Mouse(0, p.X, p.Y);
        System.Threading.Thread.Sleep(200);
        Mouse(LEFTUP, p.X, p.Y);
        System.Threading.Thread.Sleep(1500);
        try { f.BeginInvoke(new Action(f.Close)); } catch { }
      });
      t.IsBackground = true; t.Start();
    };
    Application.Run(f);
    return result;
  }
}
'@

$log = Join-Path (Resolve-Path $OutDir) "dropdlg-$Mode.log"
$dir = Join-Path $env:TEMP "rfe896"
New-Item -ItemType Directory -Force $dir | Out-Null
$intl = @(('caf' + [char]0xE9 + '.txt'), ([string][char]0x65E5 + [char]0x672C + '.txt'))
$files = @('one.txt', 'two words.txt', 'three.dat') + $intl | ForEach-Object {
  $f = Join-Path $dir $_; Set-Content $f "rfe 896"; $f }

$so = Join-Path (Resolve-Path $OutDir) "rexx-$Mode.out"
$se = Join-Path (Resolve-Path $OutDir) "rexx-$Mode.err"
$p = Start-Process -FilePath $Rexx -ArgumentList "`"$PSScriptRoot\dropdlg.rex`" $Mode `"$log`"" -PassThru -NoNewWindow -RedirectStandardOutput $so -RedirectStandardError $se
$title = "RFE 896 drop check $Mode"
$h = [IntPtr]::Zero
for ($i = 0; $i -lt 300 -and $h -eq [IntPtr]::Zero; $i++) {
  Start-Sleep -Milliseconds 200
  if ($p.HasExited) { break }
  $h = [Drop]::Find($title)
}
if ($h -eq [IntPtr]::Zero) {
  Write-Output "[$Mode] no dialog (rexx exited: $($p.HasExited))"
  $wins = Get-Process | Where-Object { $_.MainWindowTitle } | ForEach-Object { "$($_.ProcessName): $($_.MainWindowTitle)" }
  Write-Output "[$Mode] windows with a title: $($wins -join ' | ')"
  if (-not $p.HasExited) { $p.Kill() }
  Start-Sleep -Milliseconds 500
  foreach ($f in $log, $so, $se) { if (Test-Path $f) { Write-Output "[$Mode] ${f}:"; Get-Content $f } }
  exit 1
}
Start-Sleep -Milliseconds 500
[void][Drop]::SetForegroundWindow($h)
Write-Output "[$Mode] dialog $h, WS_EX_ACCEPTFILES: $([Drop]::Accepts($h))"

$targets = [ordered]@{
  'edit (100), one file'      = @([Drop]::Center($h, 100), @($files[0]))
  'list box (101), 3 files'   = @([Drop]::Center($h, 101), $files)
  'empty space, one file'     = @([Drop]::Client($h, 3, 3), @($files[1]))
  'disabled button (102)'     = @([Drop]::Center($h, 102), @($files[2]))
  'list box, two names not ASCII' = @([Drop]::Center($h, 101), @($files[3], $files[4]))
}
foreach ($k in $targets.Keys) {
  $pt = $targets[$k][0]
  $under = [Drop]::WindowFromPoint($pt)
  $eff = [Drop]::DropAt($pt, [string[]]$targets[$k][1])
  Write-Output "[$Mode] $k at ($($pt.X),$($pt.Y)), window under it $under, effect $eff"
  Start-Sleep -Milliseconds 400
}

$ss = Join-Path (Resolve-Path $OutDir) "dropdlg-$Mode.png"
try {
  $b = New-Object System.Drawing.Bitmap([System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width, [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height)
  $g = [System.Drawing.Graphics]::FromImage($b); $g.CopyFromScreen(0, 0, 0, 0, $b.Size); $b.Save($ss); $g.Dispose(); $b.Dispose()
} catch { Write-Output "[$Mode] no screenshot: $_" }

[void][Drop]::PostMessage($h, 0x0111, [IntPtr]1, [IntPtr]::Zero)   # WM_COMMAND IDOK
if (-not $p.WaitForExit(15000)) { $p.Kill(); Write-Output "[$Mode] rexx did not end; killed" }
foreach ($f in $so, $se) { if ((Test-Path $f) -and (Get-Item $f).Length) { Write-Output "[$Mode] ${f}:"; Get-Content $f } }
Write-Output "[$Mode] log:"
Get-Content $log | ForEach-Object { Write-Output "  $_" }
