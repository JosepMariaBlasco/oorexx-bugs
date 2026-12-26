-- An empty file name in every function that takes one.  The current directory
-- is an empty one: nothing may remove or move it.
say 'SysFileExists     ' SysFileExists("")
say 'SysIsFile         ' SysIsFile("")
say 'SysIsFileDirectory' SysIsFileDirectory("")
say 'SysIsFileLink     ' SysIsFileLink("")
say 'SysGetFileDateTime' SysGetFileDateTime("")
say 'SysFileDelete     ' SysFileDelete("")
say 'SysMkDir          ' SysMkDir("")
say 'SysFileCopy       ' SysFileCopy("", "../copied")
here = directory()
say 'SysFileMove       ' SysFileMove("", here".moved") 'directory:' SysIsFileDirectory(here)
if \SysIsFileDirectory(here) then say 'moved back        ' SysFileMove(here".moved", here)
say 'SysRmDir          ' SysRmDir("") 'directory:' SysIsFileDirectory(here)
