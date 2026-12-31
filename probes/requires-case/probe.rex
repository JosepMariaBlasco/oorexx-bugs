-- One package required by two others, with the same name written in two ways:
-- how many times it is loaded, and whether its class is the same for both.
parse version v; say v
parse source system .; say "system:" system
directory = .File~new("requirescase.directory")
directory~makeDir
path = directory~absolutePath
s = .File~separator
say "case sensitive:" directory~isCaseSensitive

call write "lib.cls", .array~of("say '    prolog of' .File~new(.context~package~name)~name", "::class shared public")
call pair "the same name", "lib.cls", "lib.cls"
call pair "another case in the file name", "lib.cls", "Lib.cls"
call pair "another case in the directory", path || s || "lib.cls", -
     directory~parentFile~absolutePath || s || "RequiresCase.Directory" || s || "lib.cls"
call pair "no extension", "lib", "LIB"

call write "bad.rex", .array~of("x = 1 + 'a'")
call write "callbad.rex", .array~of("call bad")
say "the program named in an error, after CALL BAD:"
call failing path || s || "callbad.rex"

do f over directory~listFiles; f~delete; end
directory~delete
exit

pair: procedure expose path s
  use arg title, first, second
  say title":" .File~new(first)~name "and" .File~new(second)~name
  call write "one.cls", .array~of('::requires "'first'"', "::routine one public", "  return .shared")
  call write "two.cls", .array~of('::requires "'second'"', "::routine two public", "  return .shared")
  call write "main.rex", .array~of("return .array~of(one() == two(), one()~new~isA(two()))", -
    '::requires "one.cls"', '::requires "two.cls"')
  -- a new process: the packages loaded stay in the instance
  call write "run.rex", .array~of("r = 'main.rex'()", "say '    same class:' r[1]', instance of one isA two:' r[2]")
  address system 'rexx "'path || s'run.rex"'
  return

failing: procedure
  use arg program
  signal on syntax
  .Routine~newFile(program)~call
  say "    no error"
  return
syntax:
  say "   " .File~new(condition("o")~program)~name
  return

write: procedure expose path s
  use arg name, lines
  f = .Stream~new(path || s || name)
  f~open("write replace")
  f~arrayOut(lines)
  f~close
  return
