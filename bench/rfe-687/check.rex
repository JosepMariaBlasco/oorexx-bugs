call setup
say SysCrc32("123456789") SysCrc32Z("123456789") SysCrc32("") 
c = SysCrc32("12345"); say SysCrc32("6789", c)
say SysCrc32File("chk.txt") SysCrc32FileZ("chk.txt", 3) SysCrc32File("empty.txt") SysCrc32File("nonexistent")
exit
setup: call RxFuncAdd 'x', 'crc32test', 'x'; return
::requires "crc32test" LIBRARY
