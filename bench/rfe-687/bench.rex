-- bench.rex method file [chunk]
parse arg method file chunk .
if chunk = "" then chunk = 1048576
call time "R"
select
  when method = "external" then do
    address system crc32cmd() file with output stem out.
    crc = out.1
  end
  when method = "cfile"  then crc = SysCrc32File(file, chunk)
  when method = "cfileZ" then crc = SysCrc32FileZ(file, chunk)
  when method = "loop" | method = "loopZ" then do
    f = .Stream~new(file)
    if f~open("read") \= "READY:" then return "ERROR"
    crc = "00000000"
    if method = "loop" then
      do while f~chars > 0
        crc = SysCrc32(f~charin(, chunk), crc)
      end
    else
      do while f~chars > 0
        crc = SysCrc32Z(f~charin(, chunk), crc)
      end
    f~close
  end
  when method = "readnochars" then do    -- the same, without CHARS per piece
    f = .Stream~new(file); f~open("read")
    do forever; x = f~charin(, chunk); if x == "" then leave; end
    f~close; crc = "-"
  end
  when method = "readonly" then do       -- the Rexx loop without the CRC
    f = .Stream~new(file); f~open("read")
    do while f~chars > 0; x = f~charin(, chunk); end
    f~close; crc = "-"
  end
end
e = time("E")
say left(method,9) right(chunk,9) crc format(e,4,2) "s"
exit
::requires "crc32test" LIBRARY

-- the external utility: crc32.exe in the current directory on Windows
::routine crc32cmd
  parse upper source os .
  if os~startsWith("WINDOWS") then return "crc32.exe"
  return "./crc32"
