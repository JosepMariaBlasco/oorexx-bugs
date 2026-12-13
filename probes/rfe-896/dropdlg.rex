/* dropdlg.rex -- RFE #896 (ooDialog connectDropFiles), for CI.
   An unattended version of Tom Dyer's dropfiles_check.rex: drag.ps1 drops
   files on it and then closes it with IDOK.  Each drop is one line in the
   log file:  drop|count|x|y|id|class|name1;name2;...

   rexx dropdlg.rex mode logFile
     mode  init   connectDropFiles in init, before the dialog exists
           later  connectDropFiles in initDialog, once it exists
           sync   as init, with willReply 'SYNC'
           none   no connectDropFiles (the dialog must not accept files) */
parse arg mode logFile
logFile = logFile~strip~strip("B", '"')
if logFile == "" then logFile = "dropdlg-"mode".log"
.local~dropLog = .stream~new(logFile)
if .dropLog~open("WRITE REPLACE") \== "READY:" then say "dropdlg: cannot open" logFile
dlg = .DropCheck~new(mode)
if dlg~initCode <> 0 then do
  .dropLog~lineout("error|the dialog could not be created ("dlg~initCode")")
  .dropLog~close
  return 1
end
dlg~execute("SHOWTOP")
.dropLog~lineout("end")
.dropLog~close
return 0

::requires "ooDialog.cls"

::class DropCheck subclass UserDialog
::attribute mode
::method init
  use arg mode
  forward class (super) arguments (.array~new) continue
  self~mode = mode
  if \self~hasMethod("CONNECTDROPFILES") then do
    .dropLog~lineout("error|no connectDropFiles in this ooDialog")
    self~initCode = 1
    return
  end
  select
    when mode == "init" then .dropLog~lineout("connect|init|" || self~connectDropFiles)
    when mode == "sync" then .dropLog~lineout("connect|sync|" || self~connectDropFiles("onDropFiles", "SYNC"))
    otherwise nop
  end
  self~create(30, 30, 260, 170, "RFE 896 drop check" mode, "CENTER")

::method defineDialog
  self~createEdit(100, 10, 10, 240, 40, "MULTILINE")
  self~createListBox(101, 10, 56, 240, 70)
  self~createPushButton(102, 10, 130, 60, 14, "DISABLED", "Disabled")
  self~createPushButton(IDOK, 195, 150, 55, 14, "DEFAULT", "OK")

::method initDialog
  if self~mode == "later" then .dropLog~lineout("connect|later|" || self~connectDropFiles)
  .dropLog~lineout("ready")

::method onDropFiles
  use arg files, point, id, control
  cls = "-"
  if control \== .nil then cls = control~class~id
  names = ""
  do f over files
    names = names || f || ";"
  end
  hex = ""
  do f over files
    hex = hex || f~substr(f~lastPos("\") + 1)~c2x || ";"
  end
  .dropLog~lineout("hex|" || hex)
  .dropLog~lineout("drop|" || files~items || "|" || point~x || "|" || point~y || "|" || id || "|" || cls || "|" || names)
  lb = self~newListBox(101)
  do f over files
    lb~add(f)
  end
  return 0
