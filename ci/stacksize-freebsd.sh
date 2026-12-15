#!/bin/sh
# How long does CALL.testGroup take on FreeBSD, and how much of it is the
# recursion of its stack size tests? Plain trunk, no patches. Each thing is
# run with each of the stack limits given (FreeBSD's default is 524288).
#
# Usage: stacksize-freebsd.sh <revision> "<stack KB> <stack KB> ..."
REV=$1
OUT=$PWD/stacksize; mkdir -p $OUT
{
uname -a
echo "stack soft: $(ulimit -Ss) KB, hard: $(ulimit -Hs) KB"
sysctl hw.physmem kern.maxssiz kern.dflssiz
swapinfo -m
} 2>&1 | tee $OUT/summary.txt
set -x
svn checkout -q -r $REV https://svn.code.sf.net/p/oorexx/code-0/main/trunk src/main || exit 1
svn checkout -q -r $REV https://svn.code.sf.net/p/oorexx/code-0/test/trunk src/test || exit 1
mkdir build
(cd build && cmake -DCMAKE_BUILD_TYPE=Release ../src/main > $OUT/cmake.log 2>&1 &&
 make -j$(sysctl -n hw.ncpu) > $OUT/make.log 2>&1) || { tail -50 $OUT/*.log; exit 1; }
set +x
b=$PWD/build; t=$PWD/src/test
PATH=$b/bin:$t:$t/framework:$PATH; LD_LIBRARY_PATH=$b/lib; export PATH LD_LIBRARY_PATH
cat > deep.rex <<'R'
parse arg how
if how = "trap" then call inherited
r = .D~new~depth
say "unwound:  " r[1] "levels," r[2] "," time("e") "s"
exit
inherited: procedure
  call time "r"; n = 0
  signal on syntax
  f:
    n += 1
    call f
  syntax: say "inherited:" n "levels," time("e") "s"
  exit
::class D
::method depth
  expose n
  n = 0
  call time "r"
  signal on syntax
  self~recurse
  syntax: return .array~of(n, condition("o")~code)
::method recurse private
  expose n
  f:
    n += 1
    call f
R
D=$PWD/deep.rex
one() {   # label, command...
    l=$1; shift
    echo "== $l: $*" | tee -a $OUT/summary.txt
    /usr/bin/time -l timeout 1500 "$@" < /dev/null > $OUT/last.log 2>&1
    echo "rc=$?" >> $OUT/last.log
    grep -E 'levels|^rc=|^Tests ran|^Failures|^Errors| real |maximum resident|swaps|block input|page faults' $OUT/last.log | tee -a $OUT/summary.txt
    cat $OUT/last.log >> $OUT/all.log
}
all() {
    one "$1" rexx $D trap
    one "$1" rexx $D
    (cd $t && one "$1" rexx testOORexx.rex -R ooRexx/base/keyword -F CALL.testGroup)
}
for kb in ${2:-8192 65536}; do (ulimit -Ss $kb; all "$((kb/1024)) MB stack"); done
