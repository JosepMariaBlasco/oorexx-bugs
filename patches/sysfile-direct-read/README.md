# sysfile-direct-read

`SysFile::read` (`common/platform/{windows,unix}/SysFile.cpp`): a buffered
read of at least `bufferSize` bytes with nothing left in the buffer goes
straight into the caller's buffer, as `write` already does, instead of in
4096-byte `_read`s. On Windows, CHARIN of large pieces of a file that is
not in the cache read at 25-74 MB/s against 300-450 MB/s for C and .NET
(crc-bench, 7/12/2026). `main.p0.patch`: `svn diff` format, `patch -p0` in
main/trunk. Not yet sent to SourceForge.
