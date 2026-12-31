#!/bin/sh
# Inside the OpenBSD VM: run one test group many times, as root and as "ci", 60 seconds
# at most each time. If it hangs: its log, its sockets and its stacks.
# Usage: repeat-openbsd.sh <revision> <group, no extension> <times>
REV=$1; GROUP=$2; TIMES=$3; OUT=$PWD/repeat; mkdir -p $OUT; chmod 777 $OUT
U=https://svn.code.sf.net/p/oorexx/code-0
get() { for i in 1 2 3 4; do svn export -q --force -r $REV $U/$1/trunk src/$1 && return; sleep 30; done; exit 1; }
mkdir src; get main; get test
mkdir build && cd build
cmake -DCMAKE_BUILD_TYPE=RelWithDebInfo ../src/main > $OUT/cmake.log 2>&1 && make -j$(sysctl -n hw.ncpuonline) > $OUT/make.log 2>&1 || { tail -40 $OUT/*.log; exit 1; }
BIN=$PWD/bin; LIB=$PWD/lib; cd ../src/test; TEST=$PWD
# say the name of each test
awk '{print} /^::method test_/ {printf "  say time() \"%s\"\n", $2}' $GROUP.testGroup > /tmp/g && cp /tmp/g $GROUP.testGroup
id ci > /dev/null 2>&1 || useradd -m -s /bin/sh ci
d=$BIN; while [ "$d" != / ]; do chmod a+x "$d"; d=$(dirname "$d"); done
cat > /tmp/one.sh <<EOF
export PATH=$BIN:$TEST:$TEST/framework:\$PATH LD_LIBRARY_PATH=$LIB
cd $TEST
exec rexx testOORexx.rex -s -R $(dirname $GROUP) -F $(basename $GROUP) < /dev/null
EOF
chmod 755 /tmp/one.sh
for u in root ci; do
  [ $u = ci ] && chown -R ci $TEST
  ok=0; hung=0; bad=0; n=0
  while [ $n -lt $TIMES ] && [ $hung -lt 5 ]; do
    n=$((n+1)); L=$OUT/$u-$n.log
    if [ $u = root ]; then sh /tmp/one.sh > $L 2>&1 & else su ci -c "sh /tmp/one.sh" > $L 2>&1 & fi
    P=$!; t=0
    while kill -0 $P 2>/dev/null && [ $t -lt 60 ]; do sleep 1; t=$((t+1)); done
    if kill -0 $P 2>/dev/null; then
      hung=$((hung+1)); echo "HANG $u run $n; last lines:"; tail -3 $L
      ps -ax -o pid,ppid,user,wchan,command | grep '[r]exx ' | grep -v 'sh ' 
      netstat -an -f inet -p tcp | grep 127.0.0
      for R in $(pgrep -x rexx); do echo "--- stacks of $R"; egdb $BIN/rexx $R -batch -ex "thread apply all bt 25" 2>&1 | grep -E '^(Thread|#)' | cut -c1-170 | tee $OUT/stacks-$u-$n-$R.txt | head -90; done
      pkill -9 -x rexx; pkill -9 -x rxapi; sleep 1
    elif grep -q '^Failures: *0$' $L && grep -q '^Errors: *0$' $L; then ok=$((ok+1)); rm $L
    else bad=$((bad+1)); echo "FAILED $u run $n"; grep -A8 -E '^\[(failure|error)' $L | head -30; fi
  done
  echo "RESULT $u: runs $n ok $ok hung $hung failed $bad"
done
exit 0
