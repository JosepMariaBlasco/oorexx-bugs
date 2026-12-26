#!/bin/sh
# NetBSD: Stream.testGroup of trunk, as it is and with a test patch.
# Run inside the NetBSD VM. Usage: stream-netbsd.sh <rev> <patchset>
R=$1; P=$PWD/patches/$2/test.patch
OUT=$PWD/stream; mkdir -p $OUT
uname -a | tee $OUT/uname.txt
svn checkout -q -r $R https://svn.code.sf.net/p/oorexx/code-0/main/trunk src/main || exit 1
svn export -q -r $R https://svn.code.sf.net/p/oorexx/code-0/test/trunk src/test || exit 1
mkdir build && cd build
cmake -DCMAKE_BUILD_TYPE=Release ../src/main > $OUT/cmake.log 2>&1 || { tail -50 $OUT/cmake.log; exit 1; }
make -j$(sysctl -n hw.ncpuonline) > $OUT/make.log 2>&1 || { tail -50 $OUT/make.log; exit 1; }
B=$PWD; cd ../src/test; T=$PWD
export PATH=$B/bin:$T:$T/framework:/usr/bin:/bin:/usr/sbin:/sbin:/usr/pkg/bin LD_LIBRARY_PATH=$B/lib
rexx -v | head -1
# does the system write the part that fits under the limit?
cat > /tmp/w.c <<'C'
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <errno.h>
#include <unistd.h>
int main(void) { char b[3000]; memset(b, 'x', 3000); int f = open("/tmp/w.out", O_CREAT|O_TRUNC|O_WRONLY, 0600);
  ssize_t n = write(f, b, 3000); fprintf(stderr, "write of 3000 bytes with ulimit -f 1: %ld (%s)\n", (long)n, n < 0 ? strerror(errno) : "ok"); return 0; }
C
cc -o /tmp/w /tmp/w.c && ( trap '' XFSZ; ulimit -f 1; /tmp/w ) 2>&1 | tee $OUT/write.txt
run() {
  for i in 1 2 3; do
    rexx testOORexx.rex -U -R ooRexx/base/class -F Stream.testGroup > $OUT/$1-$i.log 2>&1 < /dev/null
    echo "$1 run $i: $(grep -E '^ *(Tests ran|Failures|Errors):' $OUT/$1-$i.log | tr -s ' ' | tr '\n' ' ') $(grep -h 'Test:' $OUT/$1-$i.log | tr -s ' ' | tr '\n' ' ')"
  done
}
run trunk
patch -p1 < $P || exit 1
run patched
exit 0
