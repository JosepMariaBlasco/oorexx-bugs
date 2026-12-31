-- The names that a search for a program gives, next to the name on the disk.
-- The programs are written in a new directory, and all their names are in
-- lower case.  Bug #2346, the tests test_findProgram_same_directory_*.
parse version v; say v
parse source system .; say "system:" system
separator = .File~separator
directory = .File~new("probe2346.dir")
directory~makeDir
path = directory~absolutePath
say "case sensitive:" directory~isCaseSensitive

call write "beside2346.rex", "return 'found'"
call write "source2346.rex", "parse source . . s; return s"
call write "package2346.rex", "return .context~package~name"

do name over "called2346.rex", "called2346"
  call write name, "return 1"
  package = .Routine~newFile(path || separator || name)~package
  say "loaded from" name":"
  do target over "beside2346", "beside2346.rex", "beside2346.REX"
    say "  findProgram("target") ->" last(package~findProgram(target))
  end
end

call write "caller2346.rex", .array~of("call source2346", "say '  PARSE SOURCE           ->' .File~new(result)~name", -
  "call package2346", "say '  .context~package~name  ->' .File~new(result)~name")
say "called without extension, from caller2346.rex:"
.Routine~newFile(path || separator || "caller2346.rex")~call
.File~new(path || separator || "caller2346.rex")~renameTo(.File~new(path || separator || "caller2346"))
say "called without extension, from caller2346:"
.Routine~newFile(path || separator || "caller2346")~call

say "on the disk:"
do f over directory~listFiles
  say "  " f~name
  f~delete
end
directory~delete
exit

last: procedure
  use arg name
  if name == .nil then return "not found"
  return .File~new(name)~name

write: procedure expose path separator
  use arg name, lines
  s = .Stream~new(path || separator || name)
  s~open("write replace")
  if lines~isA(.array) then s~arrayOut(lines); else s~lineOut(lines)
  s~close
  return
