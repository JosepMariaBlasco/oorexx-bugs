/* #2258: what does PSM_RECALCPAGESIZES (0x0488) answer, and when?  PSM_GETCURRENTPAGEHWND (0x0476)
   checks that the handle of the sheet is good */
p = .TestPage~new( , , '', 'Page')
p~setSize(.Size~new(100, 60))
.Sheet~new(.array~of(p), , 'ooDialog test')~execute
::requires 'ooDialog.cls'
::class 'Sheet' subclass PropertySheetDialog
::method raw unguarded
  use arg when
  say left(when, 34) 'hwnd' self~hwnd 'current page' self~sendWinIntMsg('0x0476', 0, 0) -
      'recalc' self~sendWinIntMsg('0x0488', 0, 0) 'method' self~recalcPageSizes
::class 'TestPage' subclass UserPSPDialog
::method defineDialog
  self~createEdit(101, 10, 10, 80, 12)
::method initDialog
  self~propSheet~raw('initDialog of the page')
::method setActive unguarded
  use arg propSheet
  propSheet~raw('setActive')
  self~start('later', propSheet)
  return 0
::method later unguarded
  use arg propSheet
  signal on any
  call SysSleep 1
  propSheet~raw('1 s later')
  p = .BigPage~new( , , '', 'Big')
  p~setSize(.Size~new(250, 150))
  propSheet~addPage(p)
  propSheet~raw('after addPage of a larger page')
  call SysSleep 1
  propSheet~raw('1 s after that')
  signal close
any: say condition('O')~message
close: propSheet~pressButton('CANCEL')
::class 'BigPage' subclass UserPSPDialog
::method defineDialog
  self~createEdit(101, 10, 10, 80, 12)
