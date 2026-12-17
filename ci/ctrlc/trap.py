"""A command that traps Ctrl+C, cleans up for a second, and exits with 5."""
import sys, time
try:
    time.sleep(8)
    sys.exit(3)
except KeyboardInterrupt:
    time.sleep(1)
    open(sys.argv[1], "a").write("cleaned-up ")
    sys.exit(5)
