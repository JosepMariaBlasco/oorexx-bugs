-- Leave an AF_UNIX socket in the temporary directory, as a warm JVM's rxapi
-- does, then see which files there ATTRIB cannot describe (the rule of
-- SysFileTree.testGroup's attribute method with the patch)
parse arg case
tmp = .File~temporaryPath
select case case
  when 'mksocket' then do
    sock = tmp~absolutePath || .File~separator || "orx-probe.sock"
    ps = "$s=[System.Net.Sockets.Socket]::new('Unix','Stream','Unspecified');" -
         "$s.Bind([System.Net.Sockets.UnixDomainSocketEndPoint]::new('"sock"'));" -
         "$s.Listen(1); Start-Sleep 1500"
    'start "" /b pwsh -NoProfile -Command "'ps'"'
    call SysSleep 5
    address path 'attrib "'sock'"' with output stem a.
    say "exists" .File~new(sock)~exists "attrib:" a.1
  end
  when 'skips' then do
    n = 0; skipped = ""
    do f over tmp~listFiles
      n += 1
      address path 'attrib "'f~absolutePath'"' with output stem a.
      if a.0 = 0 then skipped ||= " " f~name "(no output)"
      else if \a.1~strip("T")~caselessEndsWith(f~absolutePath) then skipped ||= " " f~name
    end
    say n "files; skipped:" skipped
  end
end
