-- bug #2330: does any Windows command leave a carriage return, with no line
-- feed, at the very end of its output?  The last bytes of what it writes to a
-- file, and the last line that ADDRESS ... WITH OUTPUT gets from it
parse arg which                             -- 1 to 5: an input file; else, the commands without one
call charout 'in1.txt', 'one' || '0D0A'x || 'two' || '0D0A'x        ; call stream 'in1.txt', 'c', 'close'
call charout 'in2.txt', 'one' || '0D0A'x || 'two'                   ; call stream 'in2.txt', 'c', 'close'
call charout 'in3.txt', 'one' || '0A'x || 'two'                     ; call stream 'in3.txt', 'c', 'close'
call charout 'in4.txt', copies('0123456789abcd' || '0D0A'x, 8192)   ; call stream 'in4.txt', 'c', 'close'
call charout 'in5.txt', 'x' || copies('0123456789abcd' || '0D0A'x, 8192); call stream 'in5.txt', 'c', 'close'
commands = .array~new
if datatype(which, 'W') then do i = which to which
  f = 'in'i'.txt'
  do c over 'find /v "" <' f, 'find /v ""' f, 'findstr "." <' f, 'findstr "."' f, 'sort <' f, 'more <' f, 'more' f, 'type' f, 'fc' f f, 'type' f '| find /v ""', 'type' f '| findstr "."', 'type' f '| sort', 'type' f '| more', 'powershell -NoProfile -Command "Get-Content' f'"'
    commands~append(c)
  end
end
else do c over 'ver', 'echo x', 'echo.', 'dir /b', 'set', 'cd', 'vol', 'hostname', 'whoami', 'tasklist', 'ipconfig', 'chcp', 'where cmd', 'net user', 'sc query eventlog', 'reg query HKCU\Environment', 'attrib', 'tree', 'driverquery', 'schtasks', 'netstat -an', 'ping -n 1 127.0.0.1', 'curl --version', 'wmic os get version', 'wmic os get version | more', 'robocopy . . nothing', 'xcopy /l in1.txt x\', '<nul set /p =prompt', 'cmd /c exit'
  commands~append(c)
end
bad = 0
do c over commands
  call SysFileDelete 'out.bin'
  address cmd '('c') > out.bin 2>nul'
  size = chars('out.bin')
  raw = charin('out.bin', 1, size); call stream 'out.bin', 'c', 'close'
  o. = ''; o.0 = 0
  address cmd c with output stem o. error stem e.
  n = o.0; last = ''; if n > 0 then last = o.n
  flag = ''
  if raw~right(1) == '0D'x then flag = '<== FILE ENDS WITH CR'
  if last~right(1) == '0D'x then flag = flag '<== LAST LINE ENDS WITH CR'
  if flag \== '' then bad += 1
  say left(c, 46) right(size, 7) 'bytes, end' left(raw~right(4)~c2x, 8)', lines' right(n, 6)', last ends' last~right(3)~c2x flag
end
say commands~items 'commands,' bad 'with a final CR'
