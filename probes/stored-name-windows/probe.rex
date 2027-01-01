/* Bug #1683: the name on the disk, through ooRexx, in the cases that the tests
   cannot make (an administrator is needed).  Run it with one case. */
parse arg case .
top = "C:\StoredNameProbe"
dir = top"\Requires Case.Directory"
file = dir"\Library File.cls"
call sysMkDir top
call sysMkDir dir
if \sysFileExists(file) then call charout file, "::class probe public"
call charout file
case = case~strip
select
  when case == 'plain' then call show file~lower, file
  when case == 'not-there' then call show dir~lower"\None.TXT", dir"\None.TXT"
  when case == 'subst' then do
    address system 'subst S: "'dir'" 2>nul'
    call show "s:\library file.cls", "S:\Library File.cls"
    call show "s:\", "S:\"
    call show "s:\None.TXT", "S:\None.TXT"
  end
  when case == 'mapped' then do
    call share
    address system 'net use N: \\localhost\ProbeShare >nul 2>&1'
    call show "n:\requires case.directory\library file.cls", "N:\Requires Case.Directory\Library File.cls"
  end
  when case == 'unc' then do
    call share
    call show "\\LOCALHOST\probeshare\requires case.directory\library file.cls", "\\LOCALHOST\probeshare\Requires Case.Directory\Library File.cls"
    call show "\\LOCALHOST\probeshare\requires case.directory\None.TXT", "\\LOCALHOST\probeshare\Requires Case.Directory\None.TXT"
  end
  when case == 'link-directory' then do
    address system 'mklink /d "'top'\Link To Directory" "'dir'" >nul 2>&1'
    call show top"\link to directory\library file.cls", top"\Link To Directory\Library File.cls"
  end
  when case == 'link-file' then do
    address system 'mklink "'top'\Link To File.cls" "'file'" >nul 2>&1'
    call show top"\link to file.cls", top"\Link To File.cls"
  end
  when case == 'link-nothing' then do
    address system 'mklink "'top'\Link To Nothing.cls" "'top'\nowhere" >nul 2>&1'
    call show top"\link to nothing.cls", top"\Link To Nothing.cls"
  end
  when case == 'short' then call show "c:\progra~1\COMMON~1", "C:\Program Files\Common Files"
  when case == 'in-use' then call show "c:\PAGEFILE.SYS", "C:\pagefile.sys"
  when case == 'accent' then do
    call charout top"\Caf"'E9'x" Long Name.txt", "x"
    call charout top"\Caf"'E9'x" Long Name.txt"
    call show top"\CAF"'C9'x" LONG NAME.TXT", top"\Caf"'E9'x" Long Name.txt"
  end
  when case == 'not-listed' then do
    address system 'icacls "'dir'" /deny Everyone:(RD) >nul'
    call show file~lower, file
    address system 'icacls "'dir'" /remove:d Everyone >nul'
  end
  when case == 'case-sensitive' then do
    call sysMkDir top"\Case Sensitive"
    address system 'fsutil file setCaseSensitiveInfo "'top'\Case Sensitive" enable >nul'
    do name over "Lib.cls", "lib.cls"
      call charout top"\Case Sensitive\"name, "x"
      call charout top"\Case Sensitive\"name
    end
    call show top"\Case Sensitive\Lib.cls", top"\Case Sensitive\Lib.cls"
    call show top"\Case Sensitive\lib.cls", top"\Case Sensitive\lib.cls"
  end
  when case == 'devices' then do name over "nul", "NUL", "con", "\\.\nul", "\\.\C:", "\\.\pipe\none", "c:", "aux"
    call charout , name"="qualify(name) ""
  end
  when case == 'time' then call time4 file, "exact"
  when case == 'time-lower' then call time4 file~lower, "lower"
  when case == 'time-none' then call time4 dir"\None.cls", "none"
  when case == 'time-deep' then do
    deep = top
    do 14
      deep ||= "\LongLevelName"
      call sysMkDir deep
    end
    call charout deep"\File.cls", "x"
    call charout deep"\File.cls"
    call time4 deep"\File.cls", "deep"
  end
  when case == 'time-subst' then do
    address system 'subst S: "'dir'" 2>nul'
    call time4 "S:\Library File.cls", "subst"
  end
  when case == 'time-find' then do
    call time "R"
    do 5000
      call findIt
    end
    say "findProgram" format(time("E") * 1e6 / 5000, , 1) "us"
  end
  otherwise say "no such case" case
end
exit

findIt:
  return .context~package~findProgram(file)

show: procedure
  use arg asked, expected
  got = qualify(asked)
  if got == expected then call charout , "ok "
  else say "WRONG" got
  return

share: procedure expose top
  address system 'net share ProbeShare="'top'" /grant:everyone,full >nul 2>&1'
  return

time4: procedure
  use arg name, title
  call time "R"
  do 5000
    call qualify name
  end
  say "QUALIFY," title format(time("E") * 1e6 / 5000, , 1) "us"
  return
