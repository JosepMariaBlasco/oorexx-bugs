import os,pty,time,termios,signal,fcntl
PENDIN=getattr(termios,"PENDIN",0x20000000)      # set by the BSDs' kernels themselves
def diff(a,b): return [(i,hex(x),hex(y)) for i,(x,y) in enumerate(zip(a[:4],b[:4])) if x!=y] + ["cc"]*(a[6]!=b[6])
def same(b):
    a=termios.tcgetattr(0); d=diff(a,b); x=a[:]; y=b[:]; x[3]&=~PENDIN; y[3]&=~PENDIN
    return f"{not diff(x,y)} {d}"
open("/tmp/z.rex","w").write('k=SysGetKey("NOECHO")\nsay "key=["k"]"\n')
pid,m=pty.fork()
if pid==0:
    signal.signal(signal.SIGTTOU,signal.SIG_IGN)
    b=termios.tcgetattr(0)
    c=os.fork()
    if c==0:
        os.setpgid(0,0); os.tcsetpgrp(0,os.getpid()); signal.signal(signal.SIGTTOU,signal.SIG_DFL)
        os.execvp("rexx",["rexx","/tmp/z.rex"])
    for i in range(2):
        _,st=os.waitpid(c,os.WUNTRACED)
        print("stopped" ,os.WIFSTOPPED(st), "tty ok",same(b),flush=True)
        if not os.WIFSTOPPED(st): break
        os.tcsetpgrp(0,os.getpid()); os.killpg(c,signal.SIGCONT)  # bg
        time.sleep(.4); r,st=os.waitpid(c,os.WUNTRACED|os.WNOHANG)
        print("bg: stopped again",bool(r and os.WIFSTOPPED(st)),"tty ok",same(b),flush=True)
        os.tcsetpgrp(0,c); os.killpg(c,signal.SIGCONT); time.sleep(1.6)  # fg
        print("fg: raw",not termios.tcgetattr(0)[3]&termios.ICANON,flush=True)
    os.waitpid(c,0); os._exit(0)
time.sleep(.8); os.write(m,b"\x1a"); time.sleep(3.5); os.write(m,b"\x1a"); time.sleep(3.5); os.write(m,b"z")
try:
    while 1:
        d=os.read(m,999)
        if not d: break
        print(d.decode(),end="")
except OSError: pass
