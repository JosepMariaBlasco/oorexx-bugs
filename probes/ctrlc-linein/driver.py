"""Runs halt.rex in a pseudo-console (pywinpty) and types Ctrl+C (or Ctrl+Z
and Enter, or a line) 0.6 s after 'go'. One line per different result."""
import collections, os, re, sys, time
from winpty import PtyProcess
here = os.path.dirname(os.path.abspath(__file__))
runs = int(sys.argv[1]) if len(sys.argv) > 1 else 6
cases = [(h, t, "ctrl-c") for h in ("linein", "pull", "parse", "charin", "stdin") for t in ("trap", "notrap")]
cases += [("linein", "trap", "ctrl-z"), ("linein", "trap", "line")]
typed = {"ctrl-c": "\x03", "ctrl-z": "\x1a\r", "line": "abc\r"}
for how, trap, key in cases:
    seen = collections.Counter(); secs = collections.defaultdict(list)
    for i in range(runs):
        p = PtyProcess.spawn(["rexx", os.path.join(here, "halt.rex"), how, trap])
        out, t = "", time.time()
        while "go" not in out and time.time() - t < 20:
            try: out += p.read(1000)
            except EOFError: break
        time.sleep(0.6)
        p.write(typed[key]); t = time.time()
        while time.time() - t < 15:
            try: out += p.read(1000)
            except EOFError: break
        d = time.time() - t
        p.wait() if not p.isalive() else p.terminate(force=True)
        text = re.sub(r"\x1b\[[0-9;?]*[A-Za-z]|\x1b\][^\x07]*\x07", "", out)
        lines = [l.strip() for l in text.replace("\r", "\n").split("\n") if l.strip()]
        lines = [l for l in lines if l != "go" and not l.startswith(("^C", "abc"))]
        k = "rc %s: %s" % (p.exitstatus, " | ".join(lines)[:160])
        seen[k] += 1; secs[k].append(d)
    for k, n in seen.most_common():
        print("%s %s %s: %d of %d: %s" % (how, trap, key, n, runs, k), flush=True)
