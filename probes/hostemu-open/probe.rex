/* hostemu, EXECIO: how files are opened, one case per process */
parse arg case
f = "probe-open.txt"
call sysFileDelete f
address hostemu
s.0 = 3; s.1 = "old 1"; s.2 = "old 2"; s.3 = "old 3"
select case case
  when 'shorter' then do
    'execio * diskw "'f'" (finis stem s.'
    s.0 = 1; s.1 = "new"
    'execio * diskw "'f'" (finis stem s.'
    'execio * diskr "'f'" (finis stem r.'
    say r.0 "lines:"; do i = 1 to r.0; say "["r.i"]"; end
  end
  when 'missing' then do
    'execio * diskr "'f'" (finis stem r.'; say "rc" rc "created" .File~new(f)~exists
  end
  when 'readonly' then do      -- read it, leave it open, write to it
    'execio * diskw "'f'" (finis stem s.'
    .File~new(f)~setReadOnly
    'execio 1 diskr "'f'" (stem r.'; say "read rc" rc r.0
    'execio * diskw "'f'" (finis stem s.'; say "write rc" rc
    'execio * diskw "'f'" (finis stem s.'; say "write, not open, rc" rc
    .File~new(f)~setWritable
  end
  when 'append' then do        -- the file stays open: DISKW goes on
    'execio * diskw "'f'" (stem s.'; 'execio * diskw "'f'" (finis stem s.'
    'execio * diskr "'f'" (finis stem r.'; say r.0 "lines"
  end
  when 'directory' then do
    'execio * diskr "." (finis stem r.'; say "rc" rc
  end
  otherwise say "unknown case" case
end
call sysFileDelete f
::requires "hostemu" LIBRARY
