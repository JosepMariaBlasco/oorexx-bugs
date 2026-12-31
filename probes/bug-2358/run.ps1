# Who can use the pipe of rxapi: the same user, elevated or not, and another one.
param([string]$build, [string]$variant)
$d = 'C:\p2358'
New-Item -ItemType Directory $d | Out-Null
Copy-Item -Recurse "$build\*" $d
Copy-Item "$PSScriptRoot\client.rex" $d
& cl /nologo /W3 /Fo"$d\" /Fe"$d\filtered.exe" "$PSScriptRoot\filtered.c" advapi32.lib | Out-Null
& cl /nologo /W3 /Fo"$d\" /Fe"$d\pipeopen.exe" "$PSScriptRoot\pipeopen.c" | Out-Null
& icacls $d /grant '*S-1-5-32-545:(OI)(CI)M' /T /Q | Out-Null
Set-Location $d
$env:PATH = "$d;$env:PATH"

# a local user, only for this run
$bytes = New-Object byte[] 24
[Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$pw = ConvertTo-SecureString ('aA1!' + [Convert]::ToBase64String($bytes)) -AsPlainText -Force
New-LocalUser -Name other2358 -Password $pw | Out-Null
Add-LocalGroupMember -SID S-1-5-32-545 -Member other2358 -ErrorAction SilentlyContinue
$cred = New-Object Management.Automation.PSCredential("$env:COMPUTERNAME\other2358", $pw)

$script:n = 0
# runs a command line as: elevated, filtered or other. Gives its return code and output
function Run([string]$as, [string]$cmd, [int]$seconds = 60) {
  $script:n++
  $o = "$d\out$($script:n).txt"
  $line = "/d /c `"$cmd > $o 2>&1 < NUL`""
  switch ($as) {
    'elevated' { $p = Start-Process cmd.exe $line -PassThru -NoNewWindow -WorkingDirectory $d }
    'filtered' { $p = Start-Process "$d\filtered.exe" "cmd.exe $line" -PassThru -NoNewWindow -WorkingDirectory $d }
    'other'    { $p = Start-Process cmd.exe $line -PassThru -Credential $cred -WorkingDirectory $d }
  }
  $null = $p.Handle
  if (-not $p.WaitForExit($seconds * 1000)) { & taskkill /F /T /PID $p.Id | Out-Null; $rc = 'TIMEOUT' } else { $rc = $p.ExitCode }
  $t = if (Test-Path $o) { (Get-Content $o -Raw) -replace '\s+', ' ' } else { '(no output)' }
  return "rc=$rc $t"
}
function Servers { (Get-Process rxapi -ErrorAction SilentlyContinue | Sort-Object Id | ForEach-Object Id) -join ',' }
function Stop-Servers { Get-Process rxapi -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Milliseconds 500 }

"=== $variant"
'--- who is who (S-1-5-32-544: administrators; S-1-16-12288: high integrity; S-1-16-8192: medium)'
foreach ($as in 'elevated', 'filtered', 'other') {
  "$as : " + (Run $as 'whoami')
  $g = Run $as 'whoami /groups /fo csv /nh'
  "$as : " + (([regex]::Matches($g, '"[^"]*","[^"]*","(S-1-5-32-544|S-1-16-\d+)","[^"]*"') | ForEach-Object Value) -join ' | ')
  # only an elevated process can do this
  "$as : net session: " + (Run $as 'net session')
}

$version = (Run 'elevated' 'rexx -e "parse version v; say v"')
$version
Stop-Servers
foreach ($server in 'elevated', 'filtered') {
  "--- rxapi started by: $server"
  'start    : ' + (Run $server 'rexx client.rex')
  $ids = Servers
  "rxapi    : $ids"
  $pipe = [IO.Directory]::GetFiles('\\.\pipe\') | Where-Object { $_ -like '*ooRexx*' } | Select-Object -First 1
  $pipe = $pipe -replace '^.*pipe\\', ''
  "pipe     : $pipe"
  foreach ($client in 'elevated', 'filtered', 'other') { "open     : $client : " + (Run $client "pipeopen `"$pipe`"") }
  foreach ($client in 'elevated', 'filtered') { "client   : $client : " + (Run $client 'rexx client.rex') }
  foreach ($client in 'elevated', 'filtered') { "in a row : $client : " + (Run $client 'rexx client.rex 100' 120) }
  # at the same time: 30 processes, half elevated and half not
  $ps = foreach ($i in 1..30) {
    if ($i % 2) { Start-Process cmd.exe "/d /c `"rexx client.rex 10 > par$i.txt 2>&1 < NUL`"" -PassThru -NoNewWindow }
    else { Start-Process "$d\filtered.exe" "cmd.exe /d /c `"rexx client.rex 10 > par$i.txt 2>&1 < NUL`"" -PassThru -NoNewWindow }
  }
  $ps | Wait-Process -Timeout 180 -ErrorAction SilentlyContinue
  'together : ' + ((1..30 | ForEach-Object { "$(Get-Content par$_.txt -Raw -ErrorAction SilentlyContinue)".Trim() } | Group-Object | ForEach-Object { "$($_.Count) x '$($_.Name)'" }) -join '; ')
  "rxapi    : $(Servers) (before: $ids)"
  # the other user has an rxapi of its own
  'own rxapi: other : ' + (Run 'other' 'rexx client.rex')
  "rxapi    : $(Servers)"
  Stop-Servers
}
Remove-LocalUser other2358
exit 0
