-- many.rex method: the CRC of 1000 files of 20 KB each
parse arg method .
call SysFileTree "many" || .File~separator || "*.bin", "f.", "FO"
call time "R"
do i = 1 to f.0
  select
    when method = "external" then do
      address system crc32cmd() f.i with output stem out.
      crc = out.1
    end
    when method = "cfile" then crc = SysCrc32File(f.i)
    when method = "loop" then do
      s = .Stream~new(f.i)
      if s~open("read") \= "READY:" then iterate
      crc = "00000000"
      do while s~chars > 0
        crc = SysCrc32(s~charin(, 1048576), crc)
      end
      s~close
    end
  end
end
e = time("E")
say left(method, 9) f.0 "files" format(e,3,3) "s =" format(e / f.0 * 1000, 2, 3) "ms per file"
::requires "crc32test" LIBRARY

-- the external utility: crc32.exe in the current directory on Windows
::routine crc32cmd
  parse upper source os .
  if os~startsWith("WINDOWS") then return "crc32.exe"
  return "./crc32"
