"""Ctrl+C while rexx.exe waits for a command: how it ends, in three variants.
Mode 0 is trunk; A does not send the Ctrl+C on; B neither sends it on nor
terminates the command. One line per different result, with its count."""
import collections, json, os, subprocess, sys
here = os.path.dirname(os.path.abspath(__file__)); os.chdir(here)
runs = int(sys.argv[1]) if len(sys.argv) > 1 else 10
cases = [("none", 1), ("ping", 1), ("direct", 1), ("redirect", 1), ("trap", 1), ("ignore", 1), ("ignore", 2)]
for mode in "0AB":
    for kind, presses in cases:
        seen = collections.Counter(); secs = collections.defaultdict(list)
        for i in range(runs):
            base = os.path.join(here, "r_%s_%s_%d_%d" % (mode, kind, presses, i))
            env = dict(os.environ, ORX_CC=mode, ORX_CC_LOG=base + ".log")
            try:
                subprocess.run([sys.executable, "inner.py", base, str(presses), "command.rex", base + ".side", kind],
                               env=env, creationflags=subprocess.CREATE_NEW_CONSOLE, timeout=90)
                r = json.load(open(base))
            except Exception as e:
                r = {"rc": "harness", "seconds": 0, "out": repr(e)[:200]}
            rd = lambda f: open(f).read().strip() if os.path.exists(f) else "-"
            log = " ".join(w.split("@")[0] for w in rd(base + ".log").split())
            key = "exit %s, command: %s, signals: %s, output: %s" % (r["rc"], rd(base + ".side"), log, r["out"])
            seen[key] += 1; secs[key].append(r["seconds"])
        for key, n in seen.most_common():
            print("%s %s x%d: %d of %d, %.1f-%.1f s: %s" % (mode, kind, presses, n, runs, min(secs[key]), max(secs[key]), key[:420]), flush=True)
