-- MutexSemaphore~acquire(1.5) of a mutex that another activity holds, started
-- just after a second begins, so that it ends in a later second.  The time it
-- takes should be 1.5 s; the CPU time (from "time", outside) should be near 0.
m = .MutexSemaphore~new
h = .Holder~new; h~hold(m); call SysSleep 0.2
do 5
  call SysSleep 1 - time("L")~right(6) / 1000000
  call time "R"
  got = m~acquire(1.5)
  say "acquired:" got "after" time("E")~format(, 3) "s (asked 1.5)"
end
::class Holder
::method hold
  use arg m
  reply                             -- what follows runs in another activity
  m~acquire; call SysSleep 20; m~release
