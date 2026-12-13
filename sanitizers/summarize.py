#!/usr/bin/env python3
"""Summarise AddressSanitizer and UBSan reports of a test run.

usage: summarize.py LOGDIR SRCROOT KNOWN > summary.md

LOGDIR holds one <group>.log per test group plus the sanitizers' own
log files (<group>.asan.<pid>, <group>.ubsan.<pid>).  SRCROOT is the
directory the sources were built from: paths are shown relative to it.
Prints Markdown; exits 1 if there is a report that KNOWN does not list.
"""
import os, re, sys
from collections import OrderedDict

logdir, srcroot, knownfile = sys.argv[1:4]
srcroot = os.path.abspath(srcroot).rstrip('/') + '/'

known = []
for line in open(knownfile):
    if line.startswith('#') or not line.strip():
        continue
    parts = (line.rstrip('\n').split('\t') + ['', ''])[:3]
    known.append(parts)

def rel(path):
    path = os.path.normpath(path)
    return path[len(srcroot):] if path.startswith(srcroot) else None

UB = re.compile(r'(/[^\s:]+):(\d+):\d+: runtime error: (.*)$')
ASAN = re.compile(r'ERROR: AddressSanitizer: ([\w-]+)')
FRAME = re.compile(r'^\s+#\d+ 0x[0-9a-f]+ in (.+?) (/\S+?):(\d+)')
UBKIND = [('null pointer passed as argument', 'nonnull-attribute'),
          ('shift', 'shift'), ('misaligned', 'alignment'),
          ('null pointer', 'null'), ('overflow', 'overflow'),
          ('downcast', 'vptr'), ('member call', 'vptr')]

reports = OrderedDict()   # (kind, file, line, message) -> set of groups

def add(kind, path, line, message, group):
    key = (kind, path or '?', line, message)
    reports.setdefault(key, set()).add(group)

for name in sorted(os.listdir(logdir)):
    m = re.match(r'(.+?)\.(log|asan\.\d+|ubsan\.\d+)$', name)
    if not m:
        continue
    group = m.group(1)
    lines = open(os.path.join(logdir, name), errors='replace').read().splitlines()
    i = 0
    while i < len(lines):
        u = UB.search(lines[i])
        a = ASAN.search(lines[i])
        if u:
            path, line, msg = rel(u.group(1)), u.group(2), u.group(3)
            msg = re.sub(r'0x[0-9a-f]+', 'X', msg)
            msg = re.sub(r'-?\d{6,}', 'N', msg)
            kind = next((k for s, k in UBKIND if s in msg), 'ub')
            add(kind, path, line, msg, group)
        elif a:
            kind = a.group(1)
            path = line = None
            for j in range(i + 1, min(i + 80, len(lines))):
                f = FRAME.match(lines[j])
                if f and rel(f.group(2)):
                    path, line = rel(f.group(2)), f.group(3)
                    break
            what = re.sub(r'0x[0-9a-f]+', 'X', lines[i].split('AddressSanitizer: ', 1)[1])
            add(kind, path, line, what, group)
        i += 1

def is_known(kind, path, msg):
    for k, f, what in known:
        if k == kind and (not f or f == path) and what in msg:
            return True
    return False

new = [(k, v) for k, v in reports.items() if not is_known(k[0], k[1], k[3])]
old = [(k, v) for k, v in reports.items() if is_known(k[0], k[1], k[3])]

def table(items):
    out = ['| kind | where | groups | message |', '|---|---|---|---|']
    for (kind, path, line, msg), groups in items:
        g = sorted(groups)
        gs = ', '.join(x.replace('ooRexx_', '').replace('.testGroup', '') for x in g[:3])
        if len(g) > 3:
            gs += f' (+{len(g) - 3})'
        out.append(f'| {kind} | `{path}:{line}` | {gs} | {msg[:120]} |')
    return '\n'.join(out)

print(f'## Sanitizer reports\n')
print(f'{len(new)} new, {len(old)} known (sanitizers/known.txt).\n')
if new:
    print('### New\n')
    print(table(new) + '\n')
if old:
    print('<details><summary>Known</summary>\n')
    print(table(old) + '\n')
    print('</details>')
sys.exit(1 if new else 0)
