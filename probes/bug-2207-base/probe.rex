/* probe.rex case: bug #2207, Windows. OLE events that arrive, as window
   messages, while the thread that must run them waits for the kernel lock:
   they call into Rexx on that same thread.  Other activities compute
   meanwhile.  A lock given to the outer wait during the nested call would
   hang everything (TIMEOUT).
   "while computing": events that came in while the main program ran a loop
   with no native call, that is, during a wait for the kernel lock.          */
parse arg case .
.local~stop = .false; .local~computing = .false
.local~events = 0; .local~during = 0; .local~done = 0
select case case
  when 'no-events'   then call run 0, "short"
  when 'events'      then call run 1, "short"
  when 'events-busy' then call run 1, "busy"
  when 'events-native' then call run 1, "native"
  otherwise say "no such case"; exit 1
end
exit 0

run: procedure
  use arg ole, kind
  .local~kind = kind
  numeric digits 20
  others = .array~new
  do 3; others~append(.Worker~new~start("compute")); end
  if ole then do
    service = .OLEObject~getObject("winmgmts:\\.\root\cimv2")
    sink = .Sink~new("WbemScripting.SWbemSink", "WITHEVENTS")
  end
  queries = 0; rounds = 0; longest = 0
  t0 = time("F"); t = t0
  do while time("F") - t0 < 8000000
    if ole, queries = .local~done then do
      service~execQueryAsync(sink, "SELECT Name FROM Win32_Process")
      queries += 1
    end
    t = time("F")
    .local~computing = .true
    do 20000; rounds += 1; n = time("F"); longest = max(longest, n - t); t = n; end
    .local~computing = .false
  end
  if ole then sink~cancel
  .local~stop = .true
  total = 0
  do m over others; total += m~result; end
  say "OK" case":" .local~events "events," .local~during "while computing;" queries "queries," .local~done "done;" -
      rounds "rounds, longest wait" (longest / 1000)~format(, 1) "ms; the others" total
  return

::class Sink subclass OLEObject
::method onObjectReady unguarded
  .local~events += 1
  if .local~computing then .local~during += 1
  select case .local~kind
    when "busy" then do 20000; nop; end          -- gives up the lock inside the nested call
    when "native" then call sysSleep 0.002       -- releases it inside the nested call
    otherwise nop
  end
::method onCompleted unguarded
  .local~done += 1

::class Worker
::method compute unguarded
  n = 0
  do while \ .local~stop; do 20; nop; end; n += 1; end
  return n
