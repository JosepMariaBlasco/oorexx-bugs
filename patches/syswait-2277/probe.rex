/* Bug #2277.  Run with an XDG_RUNTIME_DIR and TMPDIR of its own, so this
   process starts rxapi.  Without the fix SysWait() never returns, and this
   process is killed after ten seconds. */
pid = SysQueryProcess("PID")
address system "(sleep 10; kill -9" pid") >/dev/null 2>&1 </dev/null &"
say "SysWait() with no child:"
say SysWait() SysWait()
if SysFork() == 0 then exit 3
say "one child:" SysWait() "and then" SysWait()
