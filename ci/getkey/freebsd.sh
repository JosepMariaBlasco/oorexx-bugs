#!/bin/sh
# #2245 on FreeBSD: SysGetKey on pseudo-terminals made by Python and by
# script(1), each step with a time limit; when one hangs, what its processes do.
OUT=$PWD/getkey-out; mkdir -p $OUT
svn checkout -q -r $1 https://svn.code.sf.net/p/oorexx/code-0/main/trunk src || exit 1
svn checkout -q -r $1 https://svn.code.sf.net/p/oorexx/code-0/test/trunk test || exit 1
(cd src && patch -p1 -i ../patches/sysgetkey-2245/main.patch) || exit 1
(cd test && patch -p1 -i ../patches/sysgetkey-2245/test.patch) || exit 1
mkdir build; (cd build && cmake -DCMAKE_BUILD_TYPE=Release ../src && make -j$(sysctl -n hw.ncpu)) > $OUT/build.log 2>&1 || { tail -50 $OUT/build.log; exit 1; }
export PATH=$PWD/build/bin:$PATH LD_LIBRARY_PATH=$PWD/build/lib
exec 2>&1
step() {
    echo "=== $1"; shift
    "$@" > $OUT/step.log 2>&1 </dev/null & p=$!
    i=0; while kill -0 $p 2>/dev/null && [ $i -lt ${LIMIT:-40} ]; do sleep 1; i=$((i+1)); done
    if kill -0 $p 2>/dev/null; then
        echo "HUNG after $i s"; ps -axo pid,ppid,pgid,state,wchan,time,command | grep -vE '\]$|ps -axo'
        for q in $(pgrep -x script) $(pgrep -x rexx); do procstat -kk $q; done
        pkill -9 -x script; pkill -9 -x rexx; pkill -9 -x sleep; kill -9 $p
    else wait $p; echo "rc=$? in $i s"; fi
    cat -v $OUT/step.log | tail -60
}
# what init's rc leaves ignored is inherited by everything started over ssh
python3 -c "import signal; print('inherited:', {s.name: str(signal.getsignal(s)) for s in (signal.SIGHUP, signal.SIGINT, signal.SIGTERM, signal.SIGTSTP)})"
cat > dfl.py <<'R'
import os, signal, sys
for s in (signal.SIGHUP, signal.SIGINT, signal.SIGQUIT, signal.SIGTERM, signal.SIGTSTP): signal.signal(s, signal.SIG_DFL)
os.execvp(sys.argv[1], sys.argv[1:])
R
DFL="python3 $PWD/dfl.py"
LIMIT=90 step "python pty" $DFL python3 ci/getkey/cases.py
step "ctrl-z" $DFL python3 ci/getkey/ctrlz.py
step "script, no rexx, stdin ends later" sh -c "(sleep 2; printf k; sleep 3) | script -q /dev/null sh -c 'echo =a; sleep 1; echo =b'"
step "script, no rexx, a key is read" sh -c "(sleep 2; printf 'k\n'; sleep 3) | script -q /dev/null sh -c 'echo =a; read x; echo =b \$x'"
echo 'say "=key ["SysGetKey("NOECHO")"]"' > k.rex
step "script and SysGetKey" sh -c "(sleep 2; printf k; sleep 3) | script -q /dev/null rexx k.rex"
cd test; export PATH=$PWD:$PWD/framework:$PATH
LIMIT=120 step "the test group, signals as inherited" rexx testOORexx.rex -s -R ooRexx/base/rexxutil/platform/unix -F SysGetKey.testGroup
LIMIT=120 step "the test group, default signals" $DFL rexx testOORexx.rex -s -R ooRexx/base/rexxutil/platform/unix -F SysGetKey.testGroup
