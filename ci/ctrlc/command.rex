/* command.rex side case: run a command, with SIGNAL ON HALT */
parse arg side kind
py = 'python' directory()'\'
signal on halt
say 'go'
select case kind
  when 'ping'     then 'ping -n 12 127.0.0.1 >nul'
  when 'direct'   then 'ping -n 12 127.0.0.1'
  when 'redirect' then address system 'ping -n 12 127.0.0.1' with output stem o.
  when 'trap'     then py'trap.py' side
  when 'ignore'   then py'ignore.py' side
  when 'none'     then call SysSleep 12
end
say 'no HALT rc='rc
exit 1
halt: say 'HALT' sigl 'rc='rc
call SysSleep 0.5
say 'still alive'
exit 0
