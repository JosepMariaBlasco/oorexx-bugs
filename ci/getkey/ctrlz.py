import os,pty,time,termios,signal,fcntl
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
        print("stopped" ,os.WIFSTOPPED(st), "tty ok",termios.tcgetattr(0)==b,flush=True)
        if not os.WIFSTOPPED(st): break
        os.tcsetpgrp(0,os.getpid()); os.killpg(c,signal.SIGCONT)  # bg
        time.sleep(.4); r,st=os.waitpid(c,os.WUNTRACED|os.WNOHANG)
        print("bg: stopped again",bool(r and os.WIFSTOPPED(st)),"tty ok",termios.tcgetattr(0)==b,flush=True)
        os.tcsetpgrp(0,c); os.killpg(c,signal.SIGCONT); time.sleep(.4)  # fg
        print("fg: raw",not termios.tcgetattr(0)[3]&termios.ICANON,flush=True)
    os.waitpid(c,0); os._exit(0)
time.sleep(.8); os.write(m,b"\x1a"); time.sleep(1.5); os.write(m,b"\x1a"); time.sleep(1.5); os.write(m,b"z"); time.sleep(1)
try:
    while 1:
        d=os.read(m,999)
        if not d: break
        print(d.decode(),end="")
except OSError: pass
