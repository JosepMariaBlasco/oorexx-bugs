/* The 18 calls of NewBuffer in ooDialog that did not look at the result. One
   case per process. It needs an interpreter made for this: with
   NEWBUFFERFAILS=1 in the environment, NewBuffer fails as with no storage. */
parse arg case .
item = .LvItem~new(0, 'text')
sub = .LvSubItem~new(0, 1, 'text')
if case \== 'dlgutil', case \== 'spi' then do
  call create case                             -- it works before...
  call charout , 'before ok; '
end
call value 'NEWBUFFERFAILS', '1', 'ENVIRONMENT'
signal on syntax
call create case
call value 'NEWBUFFERFAILS', '0', 'ENVIRONMENT'
say 'NO ERROR'
exit
syntax:
  call value 'NEWBUFFERFAILS', '0', 'ENVIRONMENT'
  call charout , 'trapped' condition('o')~code'; '
  signal off syntax
  call create case                             -- ... and after
  say 'after ok'
  exit

create: procedure expose item sub case        -- a syntax error is trapped at this level
  select case arg(1)
    when 'point' then x = .Point~new(1, 2)
    when 'size' then x = .Size~new(1, 2)
    when 'rect' then x = .Rect~new(1, 2, 3, 4)
    when 'lvitem' then x = .LvItem~new(0, 'text')
    when 'lvsubitem' then x = .LvSubItem~new(0, 1, 'text')
    when 'lvfullrow' then x = .LvFullRow~new(item, sub)
    when 'rebarbandinfo' then x = .ReBarBandInfo~new
    when 'validimage' then x = .Image~getImage(32512, 'ICON')
    when 'emptyimage' then x = .Image~getImage('there-is-none.bmp')
    when 'resourceimage' then x = .ResourceImage~new('shell32.dll')
    when 'browseforfolder' then x = .BrowseForFolder~new
    when 'openfiledialog' then x = .OpenFileDialog~new
    when 'commondialogevents' then x = .CommonDialogEvents~new
    when 'shellitemfilter' then x = .ShellItemFilter~new
    when 'tbbutton' then x = .TbButton~new(100, 'text')
    when 'dlgutil' then .DlgUtil~init
    when 'spi' then .SPI~init
    when 'daystate' then x = .DayState~new(1, 2)
  end
  return

::requires 'ooDialog.cls'
