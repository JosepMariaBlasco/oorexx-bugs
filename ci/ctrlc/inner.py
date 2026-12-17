"""In a console of its own: start rexx, send Ctrl+C to the console, report.
usage: inner.py report presses program.rex args..."""
import ctypes, json, subprocess, sys, time
k = ctypes.windll.kernel32
report, presses, args = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
k.SetConsoleCtrlHandler(None, False)                 # children must not ignore it
H = ctypes.WINFUNCTYPE(ctypes.c_int, ctypes.c_uint)
keep = H(lambda kind: 1)                             # this process survives it
k.SetConsoleCtrlHandler(keep, True)
out = open(report + ".out", "w+b")
p = subprocess.Popen(["rexx"] + args, stdout=out, stderr=subprocess.STDOUT)
while True:
    time.sleep(0.1)
    if b"go" in open(report + ".out", "rb").read() or p.poll() is not None:
        break
time.sleep(1.5)
t = time.time()
for i in range(presses):
    if i: time.sleep(1.5)
    k.GenerateConsoleCtrlEvent(0, 0)                 # Ctrl+C, to the whole console
try:
    rc = "%08X" % (p.wait(30) & 0xFFFFFFFF)
except subprocess.TimeoutExpired:
    p.kill(); rc = "TIMEOUT"
d = time.time() - t
text = " | ".join(open(report + ".out", "rb").read().decode("latin1").split("\r\n"))
json.dump({"rc": rc, "seconds": round(d, 1), "out": text[:300]}, open(report, "w"))
