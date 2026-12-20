-- probe.rex kind-depth: rec (plain recursion), call, interpret, context
parse arg kind "-" depth
signal on any name trapped
call r kind, depth
say "returned"
exit
trapped:
c = condition("o")
say kind depth c~condition c~code "lines" c~traceback~items
exit

::routine r
use arg kind, depth
if kind == "interpret" then interpret "call f depth"
else call f depth
exit
f: procedure expose kind
use arg n
if kind == "context" then x = .context~name
if n > 1 then call f n - 1
if kind == "rec" then return
raise user boom
