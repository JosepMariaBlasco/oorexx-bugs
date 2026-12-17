#!/bin/sh
# Build ooRexx trunk on DragonFly BSD without and with a patch set, and run the
# suite with the patched one. The build without it is expected to fail.
# Usage: dragonfly.sh <revision> <patch set> <full: yes|no>
REV=$1; SET=$2; FULL=${3:-yes}
HERE=$(cd "$(dirname "$0")/.." && pwd); OUT=$PWD/dragonfly; mkdir -p $OUT
NCPU=$(sysctl -n hw.ncpu); uname -a | tee $OUT/uname.txt
svn checkout -q -r $REV https://svn.code.sf.net/p/oorexx/code-0/main/trunk src/main || exit 1
svn checkout -q -r $REV https://svn.code.sf.net/p/oorexx/code-0/test/trunk src/test || exit 1
cp -R src/main src/main-p
(cd src/main-p && patch -p1 < $HERE/patches/$SET/main.patch) || exit 1
(cd src/test && patch -p1 < $HERE/patches/$SET/test.patch) || exit 1
for v in main main-p; do
    mkdir build-$v
    (cd build-$v && cmake -DCMAKE_BUILD_TYPE=Release ../src/$v > $OUT/cmake-$v.log 2>&1 &&
     make -k -j$NCPU > $OUT/make-$v.log 2>&1)
    echo "build $v: rc=$? errors: $(grep -c 'error:' $OUT/make-$v.log)" | tee -a $OUT/summary.txt
    grep 'error:' $OUT/make-$v.log | sort -u | head -20
done
B=$PWD/build-main-p; T=$PWD/src/test
[ -x $B/bin/rexx ] || { tail -50 $OUT/make-main-p.log; exit 1; }
export PATH=$B/bin:$T:$T/framework:$PATH LD_LIBRARY_PATH=$B/lib
export XDG_RUNTIME_DIR=$(mktemp -d); export TMPDIR=$XDG_RUNTIME_DIR
rexx -v | tee -a $OUT/summary.txt
rexx -e 'parse source s; say s; say .RexxInfo~platform .RexxInfo~executable' | tee -a $OUT/summary.txt
cd $T
rexx testOORexx.rex -U -R ooRexx/extensions/platform -F SysUnix.testGroup < /dev/null > $OUT/sysunix.log 2>&1
grep -E '^(Tests ran|Failures|Errors)|Test:' $OUT/sysunix.log | tee -a $OUT/summary.txt
# The whole suite, one process per group: a group that hangs costs LIMIT
# seconds, not the run (the first run hung, and told nothing).
LIMIT=300
if [ "$FULL" = yes ]; then
    mkdir -p $OUT/groups
    find ooRexx -name '*.testGroup' | sort > $OUT/groups.txt
    ran=0; bad=0; hung=0
    while read -r g; do
        log=$OUT/groups/$(echo $g | tr '/' '_').log
        rexx testOORexx.rex -U -s -f $g < /dev/null > $log 2>&1 &
        pid=$!; t=0
        while kill -0 $pid 2>/dev/null && [ $t -lt $LIMIT ]; do sleep 1; t=$((t+1)); done
        if kill -0 $pid 2>/dev/null; then
            kill -9 $pid; hung=$((hung+1)); echo "HUNG $g" | tee -a $OUT/summary.txt
        fi
        wait $pid 2>/dev/null; rc=$?
        n=$(grep -E '^Tests ran:' $log | tail -1 | awk '{print $3}'); ran=$((ran+${n:-0}))
        f=$(grep -A2 -E '^\[(failure|error)' $log | grep 'Test:' | awk '{print $2}' | tr '\n' ' ')
        if [ -n "$f" ] || [ -z "$n" ]; then
            bad=$((bad+1)); echo "rc=$rc ran=${n:--} $g: $f" | tee -a $OUT/summary.txt
        fi
    done < $OUT/groups.txt
    echo "suite: $(wc -l < $OUT/groups.txt) groups, $ran tests, $bad groups with problems, $hung hung" | tee -a $OUT/summary.txt
fi
exit 0
