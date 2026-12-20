import ctypes as C, ctypes.wintypes as W, os, subprocess, sys, threading, time
k = C.WinDLL('kernel32', use_last_error=True)
u = C.CDLL('ucrtbase')
k.CreateNamedPipeW.restype = W.HANDLE
k.CreateNamedPipeW.argtypes = [W.LPCWSTR] + [W.DWORD]*6 + [C.c_void_p]
k.ConnectNamedPipe.argtypes = [W.HANDLE, C.c_void_p]
k.WriteFile.argtypes = k.ReadFile.argtypes = [W.HANDLE, C.c_void_p, W.DWORD, C.POINTER(W.DWORD), C.c_void_p]
k.CloseHandle.argtypes = k.FlushFileBuffers.argtypes = [W.HANDLE]
k.GetFileAttributesA.restype = W.DWORD
k.GetFileAttributesA.argtypes = [C.c_char_p]
u._lseeki64.restype = C.c_longlong
u._lseeki64.argtypes = [C.c_int, C.c_longlong, C.c_int]
INVALID = W.HANDLE(-1).value
IN, OUT, DUPLEX = 1, 2, 3      # as the server sees it

class Server:
    """count instances of a pipe; send: write two lines and close, else read"""
    n = 0
    lock = threading.Lock()
    def __init__(self, mode, count, send):
        with Server.lock:
            Server.n += 1
            self.name = r'\\.\pipe\orxprobe-%d-%d' % (os.getpid(), Server.n)
        self.log = []
        for i in range(count):
            h = k.CreateNamedPipeW(self.name, mode, 0, 255, 4096, 4096, 0, None)
            if h == INVALID: self.log.append('create error %d' % C.get_last_error()); continue
            threading.Thread(target=self.serve, args=(h, send), daemon=True).start()
        time.sleep(0.2)
    def serve(self, h, send):
        ok = k.ConnectNamedPipe(h, None); e = C.get_last_error()
        self.log.append('connected' if ok or e == 535 else 'connect error %d' % e)
        n = W.DWORD()
        if send:
            b = b'one\r\ntwo\r\n'
            if not k.WriteFile(h, b, len(b), C.byref(n), None): self.log.append('write error %d' % C.get_last_error())
            else: k.FlushFileBuffers(h)
        else:
            b = C.create_string_buffer(100)
            while k.ReadFile(h, b, 100, C.byref(n), None) and n.value: self.log.append('got %r' % b.raw[:n.value])
        k.CloseHandle(h)

RDONLY, WRONLY, RDWR, APPEND, CREAT = 0, 1, 2, 8, 0x100
NOINH_BIN = 0x80 | 0x8000
DENYWR, DENYNO = 0x20, 0x40
def errs():
    a, b = C.c_int(), C.c_ulong(); u._get_errno(C.byref(a)); u._get_doserrno(C.byref(b))
    return 'errno %d, Windows error %d' % (a.value, b.value)

def crt():
    for mode, mname in ((DUPLEX, 'duplex'), (OUT, 'server writes'), (IN, 'server reads')):
        for count in (1, 4):
            s = Server(mode, count, mode != IN)
            a = k.GetFileAttributesA(s.name.encode()); e = C.get_last_error()
            time.sleep(0.2)
            print('%-13s x%d GetFileAttributes 0x%X, error %d; server: %s' % (mname, count, a, e, s.log))
            fd = u._sopen(s.name.encode(), RDONLY | NOINH_BIN, DENYNO, 0)
            print('%-13s x%d   then _sopen RDONLY: %s' % (mname, count, 'ok' if fd >= 0 else errs()))
        for flags, fname in ((RDONLY, 'RDONLY'), (WRONLY, 'WRONLY'), (RDWR, 'RDWR'), (WRONLY|CREAT, 'WRONLY|CREAT'), (RDWR|CREAT, 'RDWR|CREAT')):
            for share, shname in ((DENYWR, 'DENYWR'), (DENYNO, 'DENYNO')):
                s = Server(mode, 1, mode != IN)
                fd = u._sopen(s.name.encode(), flags | NOINH_BIN, share, 0x180)
                r = errs() if fd < 0 else 'ok'
                if fd >= 0:
                    st = C.create_string_buffer(200); rc = u._fstat64(fd, st)
                    m = int.from_bytes(st.raw[6:8], 'little')
                    r += ' fstat %d mode 0o%o isatty %d' % (rc, m, u._isatty(fd))
                    p = u._lseeki64(fd, 0, 2); r += ' lseek %d' % p + (' (%s)' % errs() if p < 0 else '')
                    u._close(fd)
                time.sleep(0.05)
                print('%-13s _sopen %-13s %s: %s; server: %s' % (mname, fname, shname, r, s.log))
            sys.stdout.flush()

def rexx():
    jobs = [(DUPLEX, 'duplex', True, o) for o in ('exists', 'read', 'read shared', 'linein', 'loop', 'charin')] + \
           [(DUPLEX, 'duplex', False, o) for o in ('write', 'both', 'both shared', 'write append', 'lineout')] + \
           [(OUT, 'server writes', True, o) for o in ('read', 'linein', 'loop')] + \
           [(IN, 'server reads', False, o) for o in ('write', 'lineout')]
    out = [None] * len(jobs)
    def run(i):
        mode, mname, send, op = jobs[i]
        for count in (1, 4):
            s = Server(mode, count, send)
            try:
                p = subprocess.run(['rexx', 'client.rex', s.name, op], capture_output=True, text=True, timeout=8)
                r = (p.stdout + p.stderr).strip()
            except subprocess.TimeoutExpired as x: r = 'TIMEOUT ' + str(x.stdout)
            time.sleep(0.2)
            out[i] = (out[i] or '') + '--- %s x%d, %s\n%s\nserver: %s\n' % (mname, count, op, r, s.log)
    t = [threading.Thread(target=run, args=(i,)) for i in range(len(jobs))]
    for x in t: x.start(); time.sleep(0.1)
    for x in t: x.join()
    print('\n'.join(out))

{'crt': crt, 'rexx': rexx}[sys.argv[1]]()
sys.stdout.flush(); os._exit(0)
