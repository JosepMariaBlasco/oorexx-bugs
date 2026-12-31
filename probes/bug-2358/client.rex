/* client.rex [ROUNDS]: a queue of its own, ROUNDS times; each one goes through
   rxapi. Says OK, or the error. */
parse arg rounds .
if rounds = '' then rounds = 1
signal on syntax
do i = 1 to rounds
  q = rxqueue('create')
  old = rxqueue('set', q)
  do j = 1 to 20
    queue 'line' j
  end
  if queued() \= 20 then do
    say 'WRONG: queued() is' queued()
    exit 3
  end
  do j = 1 to 20
    parse pull line
    if line \== 'line' j then do
      say 'WRONG:' line
      exit 3
    end
  end
  call rxqueue 'set', old
  rc = rxqueue('delete', q)
  if rc \= 0 then do
    say 'WRONG: delete gives' rc
    exit 3
  end
end
say 'OK' rounds
exit 0
syntax:
  say 'ERROR' condition('O')~code condition('O')~message
  exit 4
