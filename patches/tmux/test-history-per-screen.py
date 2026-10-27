#!/usr/bin/env python3
"""The sixel history keeps at most 16 pictures PER SCREEN (pane). Usage: test-history-per-screen.py TMUX_BINARY
A window prints 4 pictures with text between them; in its copy mode the top of its history shows them. The same is done in a SECOND window while a first window already holds
its 16 kept pictures. With a count shared by the whole server, the second window's pictures were freed as soon as they were kept (the count was already 16) and its
history showed blank space where they were; kept per screen, the second window shows as many as when it is alone. Exit 0 = it does.
Needs python3-pil and numpy, and carbonian_view's sixel encoder (/usr/lib/carbonian/notebook, the carbonian-notebook package)."""
import os, pty, sys, time, select, fcntl, termios, struct, subprocess, signal, tempfile, shutil
TMUX = os.path.abspath(sys.argv[1])
sys.path.insert(0, '/usr/lib/carbonian/notebook')
import numpy as np
from PIL import Image
import carbonian_view as cv
work = tempfile.mkdtemp(prefix='hist-count.')
sock = os.path.join(work, 'sock')
y, x = np.mgrid[0:300, 0:700]
Image.fromarray(np.stack([x * 255 // 700, y * 255 // 300, (x + y) * 255 // 1000], -1).astype(np.uint8)).save(os.path.join(work, 'p.png'))
open(os.path.join(work, 'p.sixel'), 'wb').write(cv.image_sixel(os.path.join(work, 'p.png'), (700, 300))[0])
open(os.path.join(work, 'c.conf'), 'w').write('set -g history-limit 5000\nset -ga terminal-features ",*:sixel"\n')
tm = lambda *a: subprocess.run([TMUX, '-S', sock] + list(a), capture_output=True, text=True, timeout=10)
N = 'cat p.sixel; for j in $(seq 30); do echo l$j; done'


def run():
    """tmux -vv logs which screen keeps and which frees a picture: window 1 prints 20 (16 stay kept), window 2 prints 4. Returns {screen: (kept, freed)}."""
    import glob, re
    pid, fd = pty.fork()
    if pid == 0:
        os.environ['TERM'] = 'xterm-256color'; os.environ.pop('TMUX', None); os.chdir(work)
        os.execvp(TMUX, [TMUX, '-vv', '-S', sock, '-f', os.path.join(work, 'c.conf'), 'new-session', '-s', 't',
                         'for i in $(seq 20); do %s; done; sleep 60' % N])
    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack('HHHH', 45, 160, 1600, 990))

    def pump(t):
        end = time.time() + t
        while time.time() < end:
            if select.select([fd], [], [], 0.02)[0]:
                try: os.read(fd, 1 << 20)
                except OSError: return
    pump(8)
    tm('new-window', '-c', work, 'for i in $(seq 4); do %s; done; sleep 60' % N)
    pump(5); time.sleep(1)
    txt = ''.join(open(l, errors='replace').read() for l in glob.glob(os.path.join(work, 'tmux-server-*.log')))
    os.kill(pid, signal.SIGTERM); tm('kill-server'); time.sleep(0.3)
    kept, freed = {}, {}
    for m in re.findall(r'image_keep: screen (\S+) keeps', txt): kept[m] = kept.get(m, 0) + 1
    for m in re.findall(r'image_free_hist: screen (\S+) frees', txt): freed[m] = freed.get(m, 0) + 1
    return {k: (kept[k], freed.get(k, 0)) for k in kept}


import re
res = run()
print('%s: pictures kept/freed per screen: %s' % (os.path.basename(TMUX), sorted(res.values(), reverse=True)))
shutil.rmtree(work, ignore_errors=True)
# the window with 20 keeps the last 16 (4 freed); the one with 4 keeps all 4 and frees none
sys.exit(0 if (4, 0) in res.values() and (20, 4) in res.values() else 1)
