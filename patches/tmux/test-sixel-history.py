#!/usr/bin/env python3
"""The sixel history (carbonian-sixel-history.patch): pictures kept per screen, as many as `sixel-history` says.
Usage: test-sixel-history.py TMUX_BINARY. Exit 0 = every case holds.

tmux -vv logs which screen keeps and which frees a picture; each case runs a server of its own with a pty for a
client and prints pictures with text between them (so each one scrolls into the history):
  per screen   sixel-history 16: window 1 prints 20 (4 freed), window 2 prints 4 (none freed: the count is per screen)
  default      no setting: 80 printed, 64 kept (16 freed)
  set to 5     20 printed, 15 freed
  set to 0     nothing kept
  lowered      64: 10 kept; then `set -g sixel-history 3` and one more: the 8 oldest go (11 kept, 8 freed)
Needs python3-pil and numpy, and carbonian_view's sixel encoder (/usr/lib/carbonian/notebook, the carbonian-notebook package).
"""
import fcntl
import glob
import os
import pty
import re
import select
import shutil
import signal
import struct
import subprocess
import sys
import tempfile
import termios
import time

TMUX = os.path.abspath(sys.argv[1])
sys.path.insert(0, '/usr/lib/carbonian/notebook')
import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402
import carbonian_view as cv  # noqa: E402

PRINT = 'cat p.sixel; for j in $(seq 30); do echo l$j; done'


def loop(n):
    return 'for i in $(seq %d); do %s; done' % (n, PRINT)


def run(conf, first, then=()):
    """A server with `conf`, its first window running `first`; `then`: (pause s, tmux command...) steps.
    Returns {screen: (kept, freed)}."""
    work = tempfile.mkdtemp(prefix='sixel-history.')
    sock = os.path.join(work, 'sock')
    y, x = np.mgrid[0:300, 0:700]
    Image.fromarray(np.stack([x * 255 // 700, y * 255 // 300, (x + y) * 255 // 1000], -1).astype(np.uint8)).save(os.path.join(work, 'p.png'))
    open(os.path.join(work, 'p.sixel'), 'wb').write(cv.image_sixel(os.path.join(work, 'p.png'), (700, 300))[0])
    open(os.path.join(work, 'c.conf'), 'w').write('set -g history-limit 50000\nset -ga terminal-features ",*:sixel"\n' + conf)

    def tm(*a):
        return subprocess.run([TMUX, '-S', sock] + list(a), capture_output=True, text=True, timeout=10)
    pid, fd = pty.fork()
    if pid == 0:
        os.environ['TERM'] = 'xterm-256color'
        os.environ.pop('TMUX', None)
        os.chdir(work)
        os.execvp(TMUX, [TMUX, '-vv', '-S', sock, '-f', os.path.join(work, 'c.conf'), 'new-session', '-s', 't', first + '; sleep 120'])
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack('HHHH', 45, 160, 1600, 990))

    def pump(t):
        end = time.time() + t
        while time.time() < end:
            if select.select([fd], [], [], 0.02)[0]:
                try:
                    os.read(fd, 1 << 20)
                except OSError:
                    return
    pump(10)
    for pause, *cmd in then:
        tm(*(cmd[:1] + ['-c', work] + cmd[1:] if cmd[0] == 'new-window' else cmd))
        pump(pause)
    time.sleep(1)
    log = ''.join(open(f, errors='replace').read() for f in glob.glob(os.path.join(work, 'tmux-server-*.log')))
    os.kill(pid, signal.SIGTERM)
    tm('kill-server')
    time.sleep(0.3)
    shutil.rmtree(work, ignore_errors=True)
    kept, freed = {}, {}
    for s in re.findall(r'image_keep: screen (\S+) keeps', log):
        kept[s] = kept.get(s, 0) + 1
    for s in re.findall(r'image_free_hist: screen (\S+) frees', log):
        freed[s] = freed.get(s, 0) + 1
    return {s: (kept.get(s, 0), freed.get(s, 0)) for s in set(kept) | set(freed)}


cases = [
    ('per screen', run('set -g sixel-history 16\n', loop(20), [(6, 'new-window', loop(4) + '; sleep 120')]),
     lambda r: sorted(r.values(), reverse=True) == [(20, 4), (4, 0)]),
    ('default 64', run('', loop(80)), lambda r: list(r.values()) == [(80, 16)]),
    ('set to 5', run('set -g sixel-history 5\n', loop(20)), lambda r: list(r.values()) == [(20, 15)]),
    ('set to 0', run('set -g sixel-history 0\n', loop(20)), lambda r: r == {}),
    # the pane prints 10, waits (the limit drops to 3 meanwhile), then prints one more in the same pane
    ('lowered', run('', loop(10) + '; sleep 14; ' + loop(1), [(1, 'set', '-g', 'sixel-history', '3'), (8, 'show', '-gv', 'sixel-history')]),
     lambda r: list(r.values()) == [(11, 8)]),
]
bad = 0
for name, res, ok in cases:
    good = ok(res)
    bad += not good
    print('%-11s %s  kept/freed per screen: %s' % (name, 'ok  ' if good else 'FAIL', sorted(res.values(), reverse=True)))
sys.exit(1 if bad else 0)
