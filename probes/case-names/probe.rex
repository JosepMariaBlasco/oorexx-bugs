-- What the names of files are today, asked for in another case (bugs #2374, #1683),
-- and whether a rename that only changes the case works.
parse version v; say v
s = .File~separator
home = directory()
top = .File~new("CaseNames.Directory"); top~makeDir
file = top~absolutePath || s || "Some File.txt"
call lineout file, "x"; call lineout file
low = home || s || "casenames.directory" || s || "some file.txt"
f = .File~new(low)
say "File~absolutePath:   " tail(f~absolutePath)
say "File~name:           " f~name
say "stream QUALIFY:      " tail(.Stream~new(low)~qualify)
say "QUALIFY():           " tail(qualify(low))
say "File~searchPath:     " tail(.File~searchPath("SOME file.TXT", top~absolutePath)~string)
say "SysSearchPath:       " tail(sysSearchPath("PATH", "nothing.here") "(none)")
g = .File~new(file)
say "two File objects, =: " (f = g) " same hashCode:" (f~hashCode == g~hashCode)
say "does not exist:      " tail(.File~new(home || s || "casenames.directory" || s || "New.txt")~absolutePath)
say "renameTo, case only: " g~renameTo(.File~new(top~absolutePath || s || "SOME FILE.TXT")) "->" top~list[1]
say "SysFileMove, the same:" sysFileMove(top~absolutePath || s || top~list[1], top~absolutePath || s || "some FILE.txt") "->" top~list[1]
do f over top~listFiles; f~delete; end
top~delete
exit
tail: procedure expose home
  use arg name
  return name~changeStr(home, "...")
