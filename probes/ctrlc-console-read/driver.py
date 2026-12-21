"""Runs readprobe.exe in a pseudo-console (pywinpty), types what each case
says 0.6 s after 'go', and prints the probe's report: one line per run."""
import collections, os, sys, time
from winpty import PtyProcess
here = os.path.dirname(os.path.abspath(__file__))
exe = os.path.join(here, "readprobe.exe")
runs = int(sys.argv[1]) if len(sys.argv) > 1 else 10
keys = {"ctrl-c": "\x03", "ctrl-z": "\x1a\r", "line": "abc\r"}
for mode in ("crt", "crt-cooked", "win"):
    for case, typed in keys.items():
        seen = collections.Counter()
        for i in range(runs):
            rep = os.path.join(here, "rep.txt")
            if os.path.exists(rep): os.remove(rep)
            p = PtyProcess.spawn([exe, mode, rep])
            out, t = "", time.time()
            while "go" not in out and time.time() - t < 10:
                try: out += p.read(1000)
                except EOFError: break
            time.sleep(0.6)
            p.write(typed)
            t = time.time()
            while p.isalive() and time.time() - t < 10: time.sleep(0.05)
            if p.isalive(): p.terminate(force=True)
            r = open(rep).read().strip() if os.path.exists(rep) else "no report"
            print(case, i, r, flush=True)
            # summary: everything but the timings
            seen[" ".join(w for w in r.split() if not w.split("=")[0].endswith("_ms"))] += 1
        for k, v in seen.most_common():
            print("SUMMARY %s x%d: %s" % (case, v, k), flush=True)
