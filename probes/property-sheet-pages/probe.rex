/* Property sheet pages added, inserted and removed while the sheet is open.  One case per process */
parse arg case
.local~case = case
pages = .array~new
do n over .array~of('one', 'two', 'three'); pages~append(.TestPage~new( , , '', n)); end
sheet = .PropertySheetDialog~new(pages, , 'ooDialog test')
.local~started = .false
say 'execute' sheet~execute
drop pages sheet
say 'end'
::requires 'ooDialog.cls'
::class 'TestPage' subclass UserPSPDialog
::attribute name
::method init
  expose name
  use arg , , , name
  forward class (super)
::method defineDialog
  self~createEdit(101, 10, 10, 80, 12)
::method setActive unguarded
  use arg propSheet
  if \.started then do
    .local~started = .true
    self~start('later', propSheet)
  end
  return 0
::method later unguarded
  use arg propSheet
  signal on any
  call SysSleep 1
  new = .TestPage~new( , , '', 'new')
  select case .case
    when 'none' then nop
    when 'add' then say 'addPage' propSheet~addPage(new)
    when 'insert-first' then say 'insertPage 1' propSheet~insertPage(new, 1)
    when 'insert-second' then say 'insertPage 2' propSheet~insertPage(new, 2)
    when 'insert-last' then say 'insertPage 3' propSheet~insertPage(new, 3)
    when 'remove-first' then say 'removePage 1' propSheet~removePage(1)
    when 'remove-second' then say 'removePage 2' propSheet~removePage(2)
    when 'remove-last' then say 'removePage 3' propSheet~removePage(3)
  end
  names = .array~new
  do p over propSheet~pages
    if p~isNil then names~append('.nil')
    else names~append(p~name)
  end
  say 'pages' names~makeString('LINE', ' ')
  signal close
any: say 'condition' condition('O')~message
close: propSheet~pressButton('CANCEL')
