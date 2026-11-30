"""ansi_check.py LABEL SECONDS KEYS -- COMMAND...

Run COMMAND in a pty and report the colours it emits. A program follows the
theme only if it uses palette slots 0-21 or the default colours.
"""

import fcntl
import json
import os
import pty
import re
import select
import struct
import sys
import termios
import time

label, seconds, keys = sys.argv[1], float(sys.argv[2]), sys.argv[3]
cmd = sys.argv[sys.argv.index("--") + 1 :]
env = dict(os.environ, TERM="xterm-kitty", COLORTERM="truecolor", LINES="30", COLUMNS="100")

pid, fd = pty.fork()
if pid == 0:
    os.execvpe(cmd[0], cmd, env)
fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 30, 100, 0, 0))
out, start, sent = b"", time.time(), False
while time.time() - start < seconds:
    if select.select([fd], [], [], 0.1)[0]:
        try:
            chunk = os.read(fd, 65536)
        except OSError:
            break
        if not chunk:
            break
        out += chunk
        if b"\x1b[6n" in chunk:
            os.write(fd, b"\x1b[1;1R")
        if b"\x1b[c" in chunk:
            os.write(fd, b"\x1b[?62;c")
    if not sent and keys and time.time() - start > seconds * 0.6:
        os.write(fd, keys.encode().decode("unicode_escape").encode())
        sent = True
try:
    os.kill(pid, 15)
except ProcessLookupError:
    pass

text = out.decode("utf-8", "replace")
truecolor = re.findall(r"\x1b\[[0-9;:]*?[345]8[;:]2[;:](\d+)[;:](\d+)[;:](\d+)", text)
indexed = [int(n) for n in re.findall(r"\x1b\[[0-9;:]*?[345]8[;:]5[;:](\d+)", text)]
fixed = sorted({n for n in indexed if n > 21})
print(
    json.dumps(
        {
            "app": label,
            "bytes": len(out),
            "fixed_indexes": fixed[:12],
            "truecolor": sorted({f"#{int(r):02x}{int(g):02x}{int(b):02x}" for r, g, b in truecolor})[:6],
            "theme_only": not truecolor and not fixed,
        }
    )
)
