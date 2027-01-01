# bug #2357: the texts of FormatMessage with and without IGNORE_INSERTS
import ctypes
k = ctypes.WinDLL('kernel32', use_last_error=True)
def text(code, flags):
    b = ctypes.create_string_buffer(32000)
    n = k.FormatMessageA(0x1000 | flags, None, ctypes.c_uint32(code), 0, b, 32000, None)
    return b.raw[:n].decode('mbcs') if n else None
empty, other = [], []
assert text(2, 0)            # the call itself works
for c in range(0, 20000):
    a, b = text(c, 0), text(c, 0x200)
    if a == b: continue
    (empty if a is None else other).append((c, a, b))
print('null string before, text now:', len(empty), 'up to 1000:', len([1 for e in empty if e[0] <= 1000]))
print('  without a %digit:', [e for e in empty if not any('%' + d in e[2] for d in '123456789')])
print('another text before:', len(other))
for c, a, b in other: print(c, repr(a), '\n     ', repr(b))
