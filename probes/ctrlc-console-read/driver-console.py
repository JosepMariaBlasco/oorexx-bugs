"""Like driver.py, in a real console (conhost) instead of a pseudo-console:
readprobe.exe gets a console of its own (CREATE_NEW_CONSOLE), and this driver
attaches to it and types the keys with WriteConsoleInputW, 1 s after start."""
import collections, ctypes, os, subprocess, sys, time
from ctypes import wintypes as W
k = ctypes.WinDLL("kernel32", use_last_error=True)
here = os.path.dirname(os.path.abspath(__file__))
exe = os.path.join(here, "readprobe.exe")
runs = int(sys.argv[1]) if len(sys.argv) > 1 else 10

class KEY(ctypes.Structure):
    _fields_ = [("down", W.BOOL), ("rep", W.WORD), ("vk", W.WORD), ("scan", W.WORD),
                ("ch", W.WCHAR), ("state", W.DWORD)]
class REC(ctypes.Structure):
    _fields_ = [("type", W.WORD), ("key", KEY)]

CTRL = 0x0008
def key(vk, scan, ch, state=0):
    return [REC(1, KEY(d, 1, vk, scan, ch, state)) for d in (1, 0)]
keys = {
    "ctrl-c": [REC(1, KEY(1, 1, 0x11, 0x1D, "\0", CTRL))] + key(0x43, 0x2E, "\x03", CTRL) + [REC(1, KEY(0, 1, 0x11, 0x1D, "\0", 0))],
    "ctrl-z": [REC(1, KEY(1, 1, 0x11, 0x1D, "\0", CTRL))] + key(0x5A, 0x2C, "\x1a", CTRL) + [REC(1, KEY(0, 1, 0x11, 0x1D, "\0", 0))] + key(0x0D, 0x1C, "\r"),
    "line": key(0x41, 0x1E, "a") + key(0x42, 0x30, "b") + key(0x43, 0x2E, "c") + key(0x0D, 0x1C, "\r"),
}
k.CreateFileW.restype = W.HANDLE
for mode in ("crt", "crt-cooked", "win"):
    for case, recs in keys.items():
        seen = collections.Counter()
        for i in range(runs):
            rep = os.path.join(here, "rep.txt")
            if os.path.exists(rep): os.remove(rep)
            p = subprocess.Popen([exe, mode, rep], creationflags=subprocess.CREATE_NEW_CONSOLE)
            time.sleep(1.0)
            note = ""
            k.FreeConsole()
            if not k.AttachConsole(p.pid):
                note = "attach-failed=%d" % ctypes.get_last_error()
            else:
                k.SetConsoleCtrlHandler(None, True)          # this driver ignores the Ctrl+C
                h = k.CreateFileW("CONIN$", 0xC0000000, 3, None, 3, 0, None)
                arr = (REC * len(recs))(*recs); n = W.DWORD()
                if not k.WriteConsoleInputW(h, arr, len(recs), ctypes.byref(n)):
                    note = "write-failed=%d" % ctypes.get_last_error()
                k.CloseHandle(h)
                k.FreeConsole()
                k.SetConsoleCtrlHandler(None, False)
            try: p.wait(10)
            except subprocess.TimeoutExpired: p.kill(); note += " TIMEOUT"
            r = open(rep).read().strip() if os.path.exists(rep) else "no report"
            print(case, i, r, note, flush=True)
            seen[" ".join(w for w in r.split() if not w.split("=")[0].endswith("_ms")) + " " + note] += 1
        for kk, v in seen.most_common():
            print("SUMMARY %s x%d: %s" % (case, v, kk), flush=True)
