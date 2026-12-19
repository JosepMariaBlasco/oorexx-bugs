/* the test of #2258, when setMonthDelta fails: does the dialog close? */
dlg = .TestDialog~new
dlg~create(20, 20, 200, 160, 'ooDialog test')
say 'execute' dlg~execute('SHOWTOP')
say 'end'
::requires 'ooDialog.cls'
::class 'TestDialog' subclass UserDialog
::method defineDialog
  self~createEdit(101, 10, 10, 100, 12)
  self~createMonthCalendar(102, 10, 30, 150, 110)
::method initDialog
  signal on any
  say 'before'
  calendar = self~newMonthCalendar(102)
  say calendar~sendWinIntMsg(calendar~MCM_SETMAXTODAYWIDTH, 3, 0)
  signal close
any:
  say 'trapped' condition('C')
  say condition('O')~message
close:
  say 'cancel'
  self~cancel
  say 'cancelled'
