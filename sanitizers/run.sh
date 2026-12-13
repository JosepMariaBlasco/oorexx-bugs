#!/bin/bash
# Run test groups under a sanitizer build of ooRexx, each in its own process.
#
# usage: run.sh BUILD TESTDIR LOGDIR [GROUP...]
#
# BUILD is the CMake build directory (bin/ and lib/ are used in place, no
# install); TESTDIR is test/trunk. With no GROUPs, every testGroup is run.
# One process per group: an ASan abort, or a test that hangs, costs one
# group, not the run. stdin is /dev/null: tests that read it would otherwise
# eat the list of groups.
# timeout -k: a rexx that does not end on SIGTERM (a GUARD wait, a sanitizer
# loop) gets SIGKILL a minute later.
build=$(cd "$1" && pwd); testdir=$2; logdir=$(mkdir -p "$3" && cd "$3" && pwd); shift 3
cd "$testdir"
if [ $# -eq 0 ]; then
  find ooRexx -name '*.testGroup' | sort > "$logdir/groups.txt"
else
  printf '%s\n' "$@" > "$logdir/groups.txt"
fi
export PATH=$build/bin:$PWD/framework:$PATH LD_LIBRARY_PATH=$build/lib
# ASan's frames are bigger: give the main thread room for the recursion tests
ulimit -s 65536
: > "$logdir/summary.txt"
while read -r g; do
  n=$(echo "$g" | tr '/' '_')
  # leaks: the interpreter keeps its heap to the end; ODR: SysProcess.cpp is
  # built into both librexx and librexxapi
  ASAN_OPTIONS=detect_leaks=0:detect_odr_violation=0:halt_on_error=0:log_path=$logdir/$n.asan \
  UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=0:log_path=$logdir/$n.ubsan \
    timeout -k 60 900 rexx testOORexx.rex -s -f "$g" < /dev/null > "$logdir/$n.log" 2>&1
  rc=$?
  r=$(grep -E "^Tests ran:" "$logdir/$n.log" | tail -1 | awk '{print $3}')
  f=$(grep -E "^Failures:" "$logdir/$n.log" | tail -1 | awk '{print $2}')
  e=$(grep -E "^Errors:" "$logdir/$n.log" | tail -1 | awk '{print $2}')
  echo "$rc ${r:--} ${f:--} ${e:--} $g" >> "$logdir/summary.txt"
done < "$logdir/groups.txt"
