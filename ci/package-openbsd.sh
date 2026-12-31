#!/bin/sh
# Inside the OpenBSD VM: build ooRexx, make the portable zip (target "portable") and a package
# (pkg_create), and try both as an ordinary user, with no LD_LIBRARY_PATH.
# Usage: package-openbsd.sh <folder in main/> <revision> [patch set]
SRC=$1; REV=$2; SET=$3; TOP=$PWD; OUT=$TOP/package-openbsd
mkdir -p $OUT
uname -a; cmake --version | head -1
svn export -q -r $REV https://svn.code.sf.net/p/oorexx/code-0/main/$SRC src || exit 1
[ -z "$SET" ] || (cd src && patch -p1 < $TOP/patches/$SET/main.patch) || exit 1
LVL=$(svn info --show-item last-changed-revision -r $REV https://svn.code.sf.net/p/oorexx/code-0/main/$SRC)
DIST=openbsd$(uname -r | cut -d. -f1)
mkdir build && cd build
cmake -DCMAKE_BUILD_TYPE=Release -DOS_DIST=$DIST -DORX_BLD_LVL=$LVL -DDOC_SOURCE_DIR=$TOP/pdf ../src > $OUT/cmake.log 2>&1 || { tail -40 $OUT/cmake.log; exit 1; }
make -j$(sysctl -n hw.ncpuonline) > $OUT/make.log 2>&1 || { tail -40 $OUT/make.log; exit 1; }
echo "== libraries in the build"; ls -l lib | head -30
cat > /tmp/try.rex <<'R'
parse version v; say v; say "revision" .rexxinfo~revision "library" .rexxinfo~libraryPath
say "sqrt" RxCalcSqrt(2)
::requires "rxmath" library
R
chmod 644 /tmp/try.rex
id ci > /dev/null 2>&1 || useradd -m -s /bin/sh ci

echo "== PORTABLE"
make portable > $OUT/portable.log 2>&1; echo "make portable: rc $?"; tail -15 $OUT/portable.log
Z=$(ls *-portable-*.zip 2>/dev/null)
if [ -n "$Z" ]; then
  ls -l $Z; cp $Z $OUT/
  rm -rf /home/ci/p; mkdir /home/ci/p; unzip -q $Z -d /home/ci/p; chown -R ci /home/ci/p
  su ci -c 'cd /home/ci/p/*/ && ls && ls -l lib && ./setupoorexx.sh; ./rxenv.sh rexx -v; ./rxenv.sh rexx /tmp/try.rex; echo "portable try: rc $?"; echo "without rxenv:"; bin/rexx /tmp/try.rex'
  echo "== arguments, another folder, a folder with a blank"
  cat > /tmp/args.rex <<'R'
n = .syscargs~items; o = n "arguments:"
do arg over .syscargs; o = o "[" || arg || "]"; end
say o
exit 7
R
  chmod 644 /tmp/args.rex
  mkdir "/home/ci/a b"; cp -RpP /home/ci/p/*/ "/home/ci/a b/x"; chown -R ci "/home/ci/a b"
  su ci -c 'cd /; for d in /home/ci/p/*/ "/home/ci/a b/x/"; do echo "-- $d"; sh "${d}setupoorexx.sh" 2>&1 | tail -4; "${d}rxenv.sh" rexx /tmp/args.rex "a b" "" x=1 4 5 6 7 8 9 10; echo "rc $? (7 expected)"; done'
  pkill rxapi
fi

echo "== PACKAGE"
STAGE=$TOP/stage; make DESTDIR=$STAGE install > $OUT/install.log 2>&1; echo "install: rc $?"
cd $STAGE/usr/local || exit 1
echo "== dangling links in the installation"; find . -type l | while read l; do [ -e "$l" ] || echo "$l -> $(readlink $l)"; done
# CMake does not install lib*.so on OpenBSD, only lib*.so.N: add the links by hand, to see whether the rest works
[ -n "$SET" ] || for f in lib/lib*.so.4; do b=${f%.4}; [ -e $b ] || ln -s $(basename $f) $b; done
echo "== the same tree in another folder, as in a portable zip"
rm -rf /home/ci/r; cp -RpP . /home/ci/r; chown -R ci /home/ci/r
su ci -c 'cd /home/ci/r; bin/rexx -v; bin/rexx /tmp/try.rex; echo "moved tree: rc $?"'
pkill rxapi; sleep 1
V=$(sed -n "s/^CPACK_PACKAGE_VERSION:.*=//p" $TOP/build/CMakeCache.txt); [ -n "$V" ] || V=$(ls $TOP/build | sed -n "s/^oorexx-\([0-9.]*\)-.*zip$/\1/p" | head -1); V=${V:-5.4.0}
{   echo "@cwd /usr/local"
  find . \( -type f -o -type l \) | sed 's,^\./,,' | sort
  find . -type d | sed 's,^\./,,;s,$,/,' | grep -i 'oorexx' | sort
} > $OUT/PLIST
echo "Open Object Rexx, an object-oriented scripting language" > $OUT/DESC
head -5 $OUT/PLIST; wc -l < $OUT/PLIST
P=$OUT/oorexx-$V.tgz
pkg_create -A $(uname -m) -d $OUT/DESC -D COMMENT="Open Object Rexx" -D FULLPKGPATH=lang/oorexx -D MAINTAINER="oorexx-devel@lists.sourceforge.net" -f $OUT/PLIST -B $STAGE -p /usr/local $P; echo "pkg_create: rc $?"
if [ -f $P ]; then
  ls -l $P
  pkg_add -D unsigned $P; echo "pkg_add: rc $?"
  pkg_info | grep -i rexx
  su ci -c 'cd; which rexx; rexx -v; rexx /tmp/try.rex; echo "package try: rc $?"'
  pkill rxapi
  ls -l /usr/local/lib | grep -i "rexx\|rx\|oosock\|orx"
  pkg_delete oorexx; echo "pkg_delete: rc $?"; ls /usr/local/bin | grep -i rexx; ls -d /usr/local/share/ooRexx
fi
exit 0
