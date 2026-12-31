/* Bug #2207: how fast a dialog answers while other activities compute.       */
/*                                                                            */
/*   rexx dialog2207.rex [activities [seconds]]                               */
/*                                                                            */
/* activities (default 4) only compute. The program sends the click of a      */
/* button again and again, and the time until its Rexx method runs is shown   */
/* in the window. With seconds, the dialog closes itself after that time and  */
/* the results are written to the console; without them, it stays until it is */
/* closed: move it, type in the entry line, press the buttons.                */
numeric digits 20
parse arg spinners seconds .
if spinners = "" then spinners = 4

dlg = .LoadDialog~new
dlg~spinners = spinners
dlg~seconds = seconds
if dlg~initCode \= 0 then do
  say "The dialog could not be created:" dlg~initCode
  exit 1
end
if \ dlg~create(30, 30, 230, 100, "Bug #2207:" spinners "activities compute", "VISIBLE") then do
  say "The dialog could not be created"
  exit 1
end
dlg~execute("SHOWTOP")
dlg~stopping = .true
say dlg~results
exit 0

::requires "ooDialog.cls"
::options digits 20

::class LoadDialog subclass UserDialog

::attribute spinners unguarded
::attribute seconds  unguarded
::attribute stopping unguarded
::attribute results  unguarded
::attribute clicked  unguarded

::method init
  expose stopping results clicked spinners seconds
  stopping = .false
  results = "no results"
  clicked = .EventSemaphore~new
  spinners = 4
  seconds = ""
  forward class (super)

::method defineDialog
  self~createStaticText(101, 10, 10, 210, 10, , "Starting...")
  self~createStaticText(102, 10, 24, 210, 10, , "")
  self~createEdit(103, 10, 40, 210, 12, "AUTOSCROLLH")
  self~createPushButton(104, 10, 60, 60, 14, , "Clicked", "onClicked")
  self~createPushButton(105, 80, 60, 60, 14, , "Message box", "onBox")
  self~createPushButton(2, 160, 80, 60, 14, "DEFAULT", "Close", "CANCEL")

::method initDialog
  expose spinners
  do spinners
    self~start("compute")
  end
  self~start("measure")

::method compute unguarded
  n = 0
  do while \ self~stopping
    n += 1
  end

::method onClicked unguarded
  self~clicked~post

::method onBox unguarded
  ret = MessageDialog("The numbers behind stop while this is open, and go on afterwards.", self~hwnd, "Bug #2207")

::method measure unguarded
  start = time("F")
  waits = .array~new
  lost = 0
  button = self~newPushButton(104)
  total  = self~newStatic(101)
  longest = self~newStatic(102)
  max = 0
  sum = 0
  do i = 1 while \ self~stopping
    self~clicked~reset
    t = time("F")
    -- the message that Windows sends when the button is clicked: button~click would
    -- also take the focus and the mouse, and nobody else could use the window
    self~sendMessage("0x0111", 104, button~hwnd)
    if \ self~clicked~wait(2) then lost += 1
    else do
      wait = (time("F") - t) / 1000
      waits~append(wait)
      sum += wait
      max = max(max, wait)
      total~setText("Clicks:" waits~items " average:" format(sum / waits~items, , 1) "ms  last:" format(wait, , 1) "ms")
      longest~setText("Longest:" format(max, , 1) "ms   not answered in 2 s:" lost)
    end
    if self~seconds \= "" then if time("F") - start >= self~seconds * 1000000 then leave
    call SysSleep 0.05
  end
  if waits~items > 0 then do
    sorted = waits~sortWith(.NumericComparator~new)
    self~results = "activities" self~spinners "clicks" waits~items "median" format(sorted[(sorted~items + 1) % 2], , 1) -
                   "average" format(sum / waits~items, , 1) "longest" format(max, , 1) "ms lost" lost
  end
  else self~results = "activities" self~spinners "clicks 0 lost" lost
  if self~seconds \= "" & \ self~stopping then do
    self~stopping = .true
    self~newPushButton(2)~click
  end
