/* one operation on the pipe, in a process of its own */
parse arg pipe op
s = .stream~new(pipe)
select case op
  when "read", "write", "both", "write append", "both shared", "read shared" then do
    say "open" s~open(op) s~state s~description "type" s~query("streamtype")
    if s~state == "READY" then
      if op~word(1) == "read" then call readAll
      else do; say "lineout" s~lineOut("hello") s~state; end
  end
  when "linein"  then say "linein ["s~lineIn"]" s~state s~description
  when "loop"    then call readAll
  when "charin"  then say "charin ["s~charIn(,3)"]" s~state s~description
  when "lineout" then say "lineout" s~lineOut("hello") s~state s~description
  when "exists"  then say "exists ["s~query("exists")"]"
end
say "close" s~close
exit
readAll:
  n = 0
  do while s~lines > 0, n < 5; n += 1; say "line ["s~lineIn"]"; end
  say "lines" n s~state
  return
