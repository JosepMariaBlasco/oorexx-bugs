# sends one line of that length, and keeps the pipe open for some seconds
param($name, $length, $ready, $mode, $seconds)
$p = New-Object System.IO.Pipes.NamedPipeServerStream($name, 'InOut', 1, $mode, 'Asynchronous', 65536, 65536)
$w = $p.BeginWaitForConnection($null, $null)
[IO.File]::WriteAllText($ready, 'ready')
if (-not $w.AsyncWaitHandle.WaitOne(15000)) { exit }
$p.EndWaitForConnection($w)
$b = [Text.Encoding]::ASCII.GetBytes('abc' + ('x' * ($length - 8)) + "end`r`n")
$t = $p.WriteAsync($b, 0, $b.Length)
Start-Sleep $seconds
$p.Dispose()
