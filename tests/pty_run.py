#!/usr/bin/env python3
"""Run a command in a pseudo-terminal, answering one prompt per argument.

usage: pty_run.py ANSWER... -- COMMAND...
"""
import os, pty, select, sys, time

split = sys.argv.index("--")
answers, command = sys.argv[1:split], sys.argv[split + 1:]
pid, fd = pty.fork()
if pid == 0:
    os.execvp(command[0], command)
out, seen, deadline = b"", 0, time.time() + 30
while time.time() < deadline:
    if select.select([fd], [], [], 0.2)[0]:
        try:
            chunk = os.read(fd, 4096)
        except OSError:
            break
        if not chunk:
            break
        out += chunk
    elif answers and len(out) > seen and out.rstrip().endswith((b":", b")", b"]")):
        os.write(fd, answers.pop(0).encode() + b"\n")
        seen = len(out)
sys.stdout.write(out.decode(errors="replace").replace("\r", ""))
if time.time() >= deadline:
    os.kill(pid, 9)
    sys.exit("timeout")
sys.exit(os.waitstatus_to_exitcode(os.waitpid(pid, 0)[1]))
