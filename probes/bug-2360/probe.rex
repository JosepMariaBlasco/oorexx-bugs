-- bug #2360: one case per run: api, or machine-length-how-options
parse arg case
if case~startsWith("api_") then do
  "powershell -NoProfile -ExecutionPolicy Bypass -File api.ps1" case~substr(5) "2>&1"
  exit
end
parse var case machine "-" length "-" how "-" options
if machine == "local" then machine = "."
name = "p2360-"random(1, 99999)
call SysFileDelete "ready.txt"
'start "" /b powershell -NoProfile -ExecutionPolicy Bypass -File server.ps1' name length directory()"\ready.txt >nul 2>&1 <nul"
do 150 until SysFileExists("ready.txt"); call SysSleep 0.1; end
pipe = .stream~new("\\"machine"\pipe\"name)
say pipe~open("read" options)
select case how
  when "linein" then do 2; call show pipe~linein, pipe; end
  when "chars" then do
    say "chars" pipe~chars pipe~state
    call show pipe~charin(, length - 1), pipe
    call show pipe~charin(, 5), pipe
  end
  when "arrayin" then do; a = pipe~arrayin; say a~items; call show a[1], pipe; end
end
pipe~close
exit
show: procedure; use arg s, pipe
  say length(s) "["left(s, 4)"]["right(s, 4)"]" pipe~state pipe~description
  return
