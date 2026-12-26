#!/bin/bash
# ooRexx trunk for WASI, with or without a patch set, run by wasmtime.
# wasi.sh REV PATCHSET|none "GROUPS"
set -e
rev=$1; set=$2; groups=$3; top=$PWD; w=$top/wasi; mkdir -p "$w/out"
svn export -q -r "$rev" https://svn.code.sf.net/p/oorexx/code-0/main/trunk "$w/main"
svn export -q -r "$rev" https://svn.code.sf.net/p/oorexx/code-0/test/trunk "$w/test"
if [ "$set" != none ]; then
  [ -f "patches/$set/main.patch" ] && (cd "$w/main" && patch -p1 -i "$top/patches/$set/main.patch")
  [ -f "patches/$set/test.patch" ] && (cd "$w/test" && patch -p1 -i "$top/patches/$set/test.patch")
fi
cat > "$w/run-wasm" <<R
#!/bin/sh
exec wasmtime run -W threads=y,shared-memory=y,exceptions=y -S threads=y --dir /::/ --env PWD="\$PWD" --env PATH="\$PATH" --env HOME="\$HOME" "\$@"
R
chmod +x "$w/run-wasm"
cmake -G Ninja -S "$w/main" -B "$w/build" -DCMAKE_TOOLCHAIN_FILE="$w/main/cmake/wasi-sdk-p1-threads.cmake" \
  -DWASI_SDK_PREFIX="$WASI_SDK_PATH" -DCMAKE_CROSSCOMPILING_EMULATOR="$w/run-wasm" -DCMAKE_BUILD_TYPE=Release
ninja -C "$w/build" rexx_exe rexx_img class_files
ls -l "$w/build/bin" | tee "$w/out/bin.txt"
mkdir -p "$w/path"; m=$(ls "$w"/build/bin/rexx.wasm "$w"/build/bin/rexx 2>/dev/null | head -1)
printf '#!/bin/sh\nexec %s %s "$@"\n' "$w/run-wasm" "$m" > "$w/path/rexx"; chmod +x "$w/path/rexx"
export PATH=$w/path:$w/build/bin:$PATH
set +e
{ rexx -v
  for p in "$top/patches/${PROGRAMS:-$set}"/*.rex; do
    [ -f "$p" ] || continue
    mkdir -p "$w/empty/here"; echo "== $(basename "$p")"; (cd "$w/empty/here" && timeout 120 rexx "$p" 2>&1)
    echo "the directory, seen from Linux: $([ -d "$w/empty/here" ] && echo there || echo gone)"
  done; } | tee "$w/out/programs.txt"
cd "$w/test"; export PATH=$PWD:$PWD/framework:$PATH
for g in $groups; do
  timeout 1500 rexx testOORexx.rex -U -R "$(dirname "$g")" -F "$(basename "$g")" < /dev/null > "$w/out/$(basename "$g").txt" 2>&1
  echo "== $g: rc $?"; grep -E -A6 '^\[(failure|error)\]' "$w/out/$(basename "$g").txt" | head -80
  grep -E '^(Tests ran|Failures|Errors):' "$w/out/$(basename "$g").txt" || tail -20 "$w/out/$(basename "$g").txt"
done | tee "$w/out/groups.txt"
{ echo '```'; cat "$w/out/programs.txt" "$w/out/groups.txt"; echo '```'; } >> "$GITHUB_STEP_SUMMARY"
