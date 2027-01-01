-- bug #2330: which commands leave a carriage return alone at the end of their
-- output when the input has just 4096 bytes (a line of 4094 and its line end)
parse arg input
in = 'in4k.txt'; out = 'out4k.bin'
say 'input through' input
do c over 'find /v ""', 'findstr "."', 'sort', 'more'
  do total over 4094, 4095, 4096, 4097, 8191, 8192, 8193, 65536, 131072
    do lines over 1, 2                       -- one line, or a first one of 9 characters
      data = copies('-', total - 2) || '0D0A'x
      if lines = 2 then data = '123456789' || '0D0A'x || copies('-', total - 13) || '0D0A'x
      call SysFileDelete in; call charout in, data; call stream in, 'c', 'close'
      call SysFileDelete out
      if input == 'file' then address cmd c '<' in '>' out
      else address cmd 'type' in '|' c '>' out
      size = chars(out); raw = charin(out, 1, size); call stream out, 'c', 'close'
      o. = ''; o.0 = 0
      select case input
        when 'file' then address cmd c '<' in with output stem o.
        when 'pipe' then address cmd 'type' in '|' c with output stem o.
        otherwise address cmd c with input using (data~makeArray) output stem o.
      end
      n = o.0; last = ''; if n > 0 then last = o.n
      note = ''
      if raw \== data then note = 'FILE DIFFERS,' size 'bytes, end' raw~right(6)~c2x
      if last~right(1) == '0D'x then note = note 'WITH: last line of' last~length 'ends' last~right(3)~c2x
      if note \== '' | total = 4096 then say left(c, 12) 'bytes' right(total, 6) 'lines' lines '->' n 'lines;' note
    end
  end
end
