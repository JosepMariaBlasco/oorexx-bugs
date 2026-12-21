/* Ctrl+C while a read waits for the console. usage: rexx halt.rex how trap|notrap */
parse arg how trap
if trap = 'trap' then signal on halt
say 'go'
select
  when how = 'linein'  then l = linein()
  when how = 'pull'    then pull l
  when how = 'parse'   then parse linein l
  when how = 'charin'  then l = charin()
  when how = 'stdin'   then l = .stdin~linein
end
say 'no' c2x(l)
exit 0
halt:
say 'HALT'
exit 3
