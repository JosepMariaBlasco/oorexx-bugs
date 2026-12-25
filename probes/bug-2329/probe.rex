/* bug #2329: what survives a round trip through EXECIO, one case per process */
parse arg case
f = "probe-2329.txt"
address hostemu
select case case
  when 'ticket' then do
    line.0 = 2; line.1 = 'a' || '00'x || 'b'; line.2 = copies('x', 200000)
    'execio * diskw "'f'" (finis stem line.'
    'execio * diskr "'f'" (finis stem got.'
    say got.0 length(got.1)
    'execio 1 diskr "'f'" (skip lifo finis'
    say queued()
  end
  when 'bytes' then do          -- each byte in the middle of a line
    bad = ""
    do i = 0 to 255
      s.0 = 2; s.1 = "a" || d2c(i) || "b"; s.2 = "last"
      call sysFileDelete f      -- on Windows DISKW does not truncate a file
      'execio * diskw "'f'" (finis stem s.'
      r. = ""
      'execio * diskr "'f'" (finis stem r.'
      if r.0 \== 2 | r.1 \== s.1 | r.2 \== s.2 then bad = bad d2x(i)
    end
    say "bytes that do not survive:" bad
  end
  when 'bytes-end' then do      -- each byte at the end of a line
    bad = ""
    do i = 0 to 255
      s.0 = 2; s.1 = "a" || d2c(i); s.2 = "last"
      call sysFileDelete f      -- on Windows DISKW does not truncate a file
      'execio * diskw "'f'" (finis stem s.'
      r. = ""
      'execio * diskr "'f'" (finis stem r.'
      if r.0 \== 2 | r.1 \== s.1 | r.2 \== s.2 then bad = bad d2x(i)
    end
    say "bytes that do not survive:" bad
  end
  when 'shorter' then do        -- fewer lines over a longer file
    s.0 = 3; s.1 = "old 1"; s.2 = "old 2"; s.3 = "old 3"
    'execio * diskw "'f'" (finis stem s.'
    s.0 = 1; s.1 = "new"
    'execio * diskw "'f'" (finis stem s.'
    'execio * diskr "'f'" (finis stem r.'
    say r.0 "lines:"; do i = 1 to r.0; say "["r.i"]"; end
  end
  when 'huge' then do
    s.0 = 2; s.1 = "a"; s.2 = "b"
    'execio * diskw "'f'" (finis stem s.'
    'execio 4294967297 diskr "'f'" (finis stem r.'; say rc r.0
    'execio 1 diskr "'f'" 4294967297 (finis stem r.'; say rc r.0
  end
  when 'speed' then do          -- 200000 lines of 100 characters
    s.0 = 200000; do i = 1 to s.0; s.i = copies("x", 100); end
    call time 'r'
    'execio * diskw "'f'" (finis stem s.'; w = time('r')
    'execio * diskr "'f'" (finis stem r.'; say "write" w "read" time('e') "lines" r.0
  end
  otherwise say "unknown case" case
end
call sysFileDelete f
::requires "hostemu" LIBRARY
