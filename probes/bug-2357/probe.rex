parse arg case
select case case
  when 'texts' then do code over 107, 106, 129, 193; call charout , code '['SysGetErrorText(code)'] '; end
  when 'count' then do
    n = 0; list = ''
    do code = 0 to 1000
      if SysGetErrorText(code)~pos('%') > 0 then do; n += 1; list ||= ' 'code; end
    end
    say n list
  end
  when 'none' then say '['SysGetErrorText(2147483647)']' '['SysGetErrorText(-1)']' '['SysGetErrorText(0)']'
end
