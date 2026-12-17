"""A command that ignores Ctrl+C, and exits with 7 after 5 seconds."""
import signal, sys, time
signal.signal(signal.SIGINT, signal.SIG_IGN)
end = time.time() + 5
while time.time() < end:
    time.sleep(0.1)
open(sys.argv[1], "a").write("ran-to-the-end ")
sys.exit(7)
