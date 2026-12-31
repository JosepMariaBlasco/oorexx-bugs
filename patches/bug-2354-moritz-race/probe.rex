/* Bug #2354: setReadOnly and setWritable on what is not an ordinary file.   */
/* Each line: the case, the mode before, after setReadOnly, after setWritable */
parse source . . me
address system
'id -un'
d = value("TMPDIR", , "ENVIRONMENT")
if d == "" then d = "/tmp"
d = d"/p2354"
'rm -rf' d'; mkdir' d
call directory d
'echo x >file; chmod 644 file;   echo x >none; chmod 000 none'
'echo x >exec; chmod 100 exec;   echo x >wonly; chmod 200 wonly'
'mkdir dir dirwx dirnone; chmod 755 dir; chmod 300 dirwx; chmod 000 dirnone'
'mkfifo fifo; chmod 644 fifo'
'nc -lU sock >/dev/null 2>&1 </dev/null & p=$!; sleep 1; kill $p 2>/dev/null; chmod 644 sock'
'ln -s nowhere dangling; ln -s loop loop; ln -s file link'
do name over .array~of("file","none","exec","wonly","dir","dirwx","dirnone","fifo","sock","link","dangling","loop","/dev/null")
  if name == "/dev/null" then do      -- look, change nothing for good
    call show name; iterate
  end
  call show name
end
/* A writer that waits for a reader on a named pipe: does it notice?         */
'(echo hello >fifo; echo "writer ended, rc=$?" >writer.out) >/dev/null 2>&1 &'
call SysSleep 1
say "fifo writer before:" exists("writer.out")
.File~new(d"/fifo")~setWritable
call SysSleep 1
say "fifo writer after: " exists("writer.out")
'cat writer.out 2>/dev/null; [ -f writer.out ] || cat fifo; chmod -R 700 .; cd /; rm -rf' d
/* The link that changes, against the change by name (race3.c)               */
call directory "/tmp"
exe = "/tmp/race3."SysQueryProcess("PID")
'cc -O1 -o' exe filespec("location", me)"race3.c || echo race3.c does not compile"
address system 'id -u' with output stem uid.
users = uid.1
if uid.1 = 0 then users = "0 65534"
do u over users~makeArray(" "); do m over .array~of("dangling", "socket"); do i = 1 to 3
  exe "setWritable" m 15 u
end; end; end
'rm -f' exe
exit 0
show: procedure expose d
  parse arg name
  f = .File~new(name)
  before = mode(name)
  if name == "/dev/null" then do
    f~setWritable                     -- 666 stays 666
    say left(name, 10) before "setWritable" mode(name); return
  end
  f~setReadOnly; m1 = mode(name)
  f~setWritable; m2 = mode(name)
  say left(name, 10) before "setReadOnly" m1 "setWritable" m2
  return
mode: procedure
  parse arg name
  o = .array~new
  address system 'ls -ldL "'name'" 2>/dev/null || echo ?' with output using (o)
  return o[1]~word(1)
exists: procedure
  parse arg name
  if SysFileExists(name) then return "ended"
  return "waiting"
