#!/bin/sh
# The whole suite of plain trunk on FreeBSD, with a given stack limit. Every ten
# seconds it notes the memory of the rexx processes and the last group started,
# so that it can be seen where a run is killed.
# Usage: suite-freebsd.sh <revision> <stack limit in KB | default>
REV=$1; STACK=$2
OUT=$PWD/suite-freebsd; mkdir -p $OUT
{ uname -a; sysctl hw.physmem hw.ncpu kern.maxssiz; echo "stack soft $(ulimit -S -s), hard $(ulimit -H -s)"; swapinfo; } | tee $OUT/system.txt
svn checkout -q -r $REV https://svn.code.sf.net/p/oorexx/code-0/main/trunk src/main || exit 1
svn checkout -q -r $REV https://svn.code.sf.net/p/oorexx/code-0/test/trunk src/test || exit 1
mkdir build
(cd build && cmake -DCMAKE_BUILD_TYPE=Release ../src/main > $OUT/cmake.log 2>&1 &&
 make -j$(sysctl -n hw.ncpu) > $OUT/make.log 2>&1) || { tail -50 $OUT/make.log; exit 1; }
b=$PWD/build; t=$PWD/src/test; rt=$(mktemp -d)
[ "$STACK" = default ] || ulimit -S -s $STACK
echo "stack for the suite: $(ulimit -S -s)" | tee -a $OUT/system.txt
(while :; do
    echo "$(date +%T) free=$(sysctl -n vm.stats.vm.v_free_count)pages rexx(rss vsz KB): $(ps -axo rss,vsz,comm | awk '$3 ~ /^rexx$/ {printf "%s %s; ", $1, $2}') | $(grep -a testGroup $OUT/suite.log 2>/dev/null | tail -1 | cut -c1-150)"
    sleep 10
 done) > $OUT/memory.txt &
mon=$!
cd $t
export XDG_RUNTIME_DIR=$rt TMPDIR=$rt PATH=$b/bin:$t:$t/framework:$PATH LD_LIBRARY_PATH=$b/lib
rexx -v | head -1 | tee -a $OUT/system.txt
date +%T
{ rexx testOORexx.rex -s < /dev/null 2>&1; echo "rc $?" > $OUT/rc.txt; } | cat > $OUT/suite.log
date +%T
kill $mon
cat $OUT/rc.txt
dmesg | tail -30 > $OUT/dmesg.txt
grep -i kill $OUT/dmesg.txt
echo "last lines of the log:"; tail -5 $OUT/suite.log | cut -c1-200
grep -aE "Tests ran|Failures:|Errors:|Test: |Framework exception" $OUT/suite.log
exit 0
