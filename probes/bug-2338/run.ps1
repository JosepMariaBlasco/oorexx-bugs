# bug #2338: start rexx with no rxapi running, with rxapi.exe in three places.
param([string]$build, [string]$variant)
$ErrorActionPreference = 'Continue'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$work = Join-Path $env:RUNNER_TEMP 'b2338'
$ifeo = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\rexx.exe'
$base = $env:PATH
New-Item -ItemType Directory -Force "$work\private", "$work\onpath", "$work\cwd" | Out-Null
Copy-Item -Recurse -Force "$build\*" "$work\private"
Remove-Item -Force "$work\private\rxapi.exe"
Copy-Item -Force "$build\*" "$work\onpath" -Include rxapi.exe, *.dll
Set-Location "$work\cwd"
'' | Set-Content empty.txt
function One($name, $exe, $path, $heap) {
  Get-Process rxapi -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep -Milliseconds 700
  $env:PATH = $path
  foreach ($prog in 'say', 'services') {
    Get-Process rxapi -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Milliseconds 500
    if ($prog -eq 'say') { $a = '-e "say 1"' } else { $a = "`"$here\start.rex`"" }
    $p = Start-Process -FilePath $exe -ArgumentList $a -NoNewWindow -PassThru -RedirectStandardOutput o.txt -RedirectStandardError e.txt -RedirectStandardInput empty.txt
    $null = $p.Handle
    if (-not $p.WaitForExit(90000)) { $p.Kill(); $rc = 'TIMEOUT' } else { $rc = '0x{0:X8}' -f $p.ExitCode }
    $api = [bool](Get-Process rxapi -ErrorAction SilentlyContinue)
    $out = ((Get-Content o.txt, e.txt -Raw) -join ' ') -replace '\s+', ' '
    Write-Output "$variant | $heap | $name | $prog | rc=$rc | rxapi running=$api | $out"
  }
  $env:PATH = $base
}
$sys = "$env:SystemRoot\system32;$env:SystemRoot"
Write-Output ("rxapi.exe found on the plain PATH: " + [bool](Get-Command rxapi.exe -ErrorAction SilentlyContinue))
foreach ($heap in 'normal heap', 'page heap') {
  if ($heap -eq 'page heap') {
    New-Item -Force $ifeo | Out-Null
    New-ItemProperty -Force $ifeo -Name GlobalFlag -PropertyType DWord -Value 0x02000000 | Out-Null
    New-ItemProperty -Force $ifeo -Name PageHeapFlags -PropertyType DWord -Value 3 | Out-Null
  }
  One 'control: rxapi beside rexx' "$build\rexx.exe" $sys $heap
  One 'no rxapi anywhere' "$work\private\rexx.exe" $sys $heap
  One 'rxapi on PATH only' "$work\private\rexx.exe" "$sys;$work\onpath" $heap
}
Remove-Item -Force -Recurse $ifeo -ErrorAction SilentlyContinue
Get-Process rxapi -ErrorAction SilentlyContinue | Stop-Process -Force
exit 0
