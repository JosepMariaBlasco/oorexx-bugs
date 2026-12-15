import threading,os,pty,fcntl,sys,time,signal,termios,subprocess
prog='''signal on halt
k = SysGetKey(%s)
say "key=["k"]" k~length
call SysSleep 1.5
say "end"
exit
halt: say "HALT" condition("D") "line" sigl
'''
def case(name,opt,act,expect):
    open("/tmp/g.rex","w").write(prog%opt)
    m,s=pty.openpty(); before=termios.tcgetattr(s)
    def pre():
        os.setsid(); import fcntl; fcntl.ioctl(0,termios.TIOCSCTTY,0)
    # an intermediate shell-less child: session leader is rexx itself's parent
    p=subprocess.Popen(["rexx","/tmp/g.rex"],stdin=s,stdout=s,stderr=s,preexec_fn=pre)
    got=[]
    def drain():
        try:
            while True:
                d=os.read(m,999)
                if not d: break
                got.append(d)
        except OSError: pass
    threading.Thread(target=drain,daemon=True).start()
    time.sleep(.7); notes=act(m,s,p) or ""
    t=time.time()
    while p.poll() is None and time.time()-t<4: time.sleep(.05)
    st=subprocess.check_output(['ps','-o','state=','-p',str(p.pid)],text=True).strip() if p.poll() is None else None
    if st: p.kill(); p.wait()
    # (the BSDs revoke the terminal when its session leader ends)
    # (the BSDs revoke the terminal when its session leader ends)
    try: after=termios.tcgetattr(s)
    except termios.error: after=None
    time.sleep(.1); out=b"".join(got)
    print(f"{name:34} rc={p.returncode} {'HUNG '+st if st else ''} tty={'ok' if after==before else 'revoked' if after is None else 'CHANGED'} {notes} {out}")
w=lambda b:(lambda m,s,p:os.write(m,b) and None)
def sig(x): return lambda m,s,p:os.kill(p.pid,x)
def keythen(x):
    def f(m,s,p): os.write(m,b"k"); time.sleep(.5); x(m,s,p)
    return f
def raw(m,s,p):
    a=termios.tcgetattr(s)[3]; os.write(m,b"k"); return f"icanon={bool(a&termios.ICANON)} echo={bool(a&termios.ECHO)}"
def stopcont(m,s,p):
    os.write(m,b"\x1a"); time.sleep(.4)
    st=subprocess.check_output(['ps','-o','state=','-p',str(p.pid)],text=True).strip(); c=bool(termios.tcgetattr(s)[3]&termios.ICANON)
    os.kill(p.pid,signal.SIGCONT); time.sleep(.4); r=not(termios.tcgetattr(s)[3]&termios.ICANON)
    os.write(m,b"z"); return f"stopped={st} icanon-while-stopped={c} raw-again={r}"
case("key","",raw,0); case("key noecho","'NOECHO'",raw,0)
case("Ctrl-C while waiting","",w(b"\x03"),0); case("Ctrl-C while waiting, noecho","'NOECHO'",w(b"\x03"),0)
case("TERM while waiting","",sig(signal.SIGTERM),0); case("HUP while waiting","",sig(signal.SIGHUP),0)
case("Ctrl-\\ while waiting","",w(b"\x1c"),0); case("SEGV while waiting","",sig(signal.SIGSEGV),0)
case("Ctrl-C after the key","",keythen(w(b"\x03")),0); case("TERM after the key","",keythen(sig(signal.SIGTERM)),0)
case("Ctrl-\\ after the key","",keythen(w(b"\x1c")),0)
case("STOP, CONT (not catchable)","",lambda m,s,p:(os.kill(p.pid,signal.SIGSTOP),time.sleep(.3),os.kill(p.pid,signal.SIGCONT),time.sleep(.3),os.write(m,b"q")) and "",0)
# Ctrl-Z: an orphaned process group ignores the stop; give it a parent in the session
