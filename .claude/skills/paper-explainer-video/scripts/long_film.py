"""Final render, music mix and checks for a long film (made for « Samouraïs », 42:48, 31 acts).

  python SK/scripts/long_film.py render [--jobs 4]     every act at full quality into out/final; finished acts are skipped,
                                                       so run it again after a stop; delete an act's file to redo it
                                                       (an act that another render is still drawing is refused, not drawn twice)
  python SK/scripts/long_film.py mix BED.wav [CARDS.wav] [--bed 0.5] [--ratio 2]
                                                       joins the acts and lays the music under the voice: out/final/film.mp4
                                                       « Les oni »'s approved level, no cards: --bed 0.5 --ratio 2
  python SK/scripts/long_film.py check                 length, voice sync through the film, loudness
  python SK/scripts/long_film.py copy MB               a lighter copy of about MB megabytes (Drive, viewing)

Run from the project, or set VOX_PROJECT. Set VOX_LANG / VOX_LOOK as for the drafts.
"""
import fcntl, glob, os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
P = os.path.abspath(os.environ.get('VOX_PROJECT', os.getcwd()))
F = os.path.join(P, 'out', 'final')
FILM = os.path.join(F, 'film.mp4')
SOUND = os.path.join(F, 'film_sound.m4a')
RUN = ("import sys,importlib,vox;n=sys.argv[1];m=importlib.import_module('act'+n);"
       "vox.render_video(m.frame,m.END,m.CLIPS,sys.argv[2],sys.argv[3])")


def acts():
    return sorted(int(m[1]) for f in glob.glob(os.path.join(P, 'act*.py')) if (m := re.search(r'act(\d+)\.py$', f)))


def act(n):
    return os.path.join(F, f'act{n}.mp4')


def dur(f, s='v'):
    r = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', s, '-show_entries', 'stream=duration', '-of', 'csv=p=0', f], capture_output=True, text=True).stdout
    return float(r.strip().split('\n')[0])


def render(jobs):
    os.makedirs(os.path.join(F, '_part'), exist_ok=True)
    env = dict(os.environ, VOX_PROJECT=P, VOX_CRF='12', VOX_PRESET='medium', VOX_ABR='320k', OMP_NUM_THREADS='1', OPENBLAS_NUM_THREADS='1',
               PYTHONPATH=os.pathsep.join([HERE, P, os.environ.get('PYTHONPATH', '')]))

    def one(n):
        if os.path.exists(act(n)):
            return n, 'kept'
        part = os.path.join(F, '_part', f'act{n}.mp4')
        # the lock is handed to the act's own process: it holds even if the render that started it was stopped and the act lives on
        lock = open(os.path.join(F, '_part', f'act{n}.lock'), 'w')
        try: fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            s = 'FAILED: another process is still drawing it; stop it or let it finish'
            print(time.strftime('%H:%M'), 'act', n, s, flush=True); return n, s
        with lock, open(os.path.join(F, '_part', f'act{n}.log'), 'w') as log:
            r = subprocess.run([sys.executable, '-c', RUN, str(n), part, os.path.join(F, f'_work_act{n}')], cwd=P, env=env, stdout=log, stderr=log,
                               pass_fds=[lock.fileno()])
        if r.returncode or not os.path.exists(part):
            s = 'FAILED, see out/final/_part/' + f'act{n}.log'
        else:
            os.replace(part, act(n)); s = 'done'      # a half-written act never has the final name
        print(time.strftime('%H:%M'), 'act', n, s, flush=True)
        return n, s
    with ThreadPoolExecutor(jobs) as pool:
        bad = [n for n, s in pool.map(one, acts()) if s.startswith('FAILED')]
    sys.exit(f'failed: {bad}' if bad else print('ALL'))


def mix(bed, cards=None, level=-1.5, ratio=3):
    gone = [n for n in acts() if not os.path.exists(act(n))]
    if gone: sys.exit(f'not joined: acts {gone} are not rendered')
    lst = os.path.join(F, 'acts.txt')                 # joined on the fly: no second full-size file on the disk
    open(lst, 'w').write(''.join(f"file '{act(n)}'\n" for n in acts()))
    # aresample fills the few ms of sound missing at the end of each act: without it the voice drifts early, act after act
    g = ('[0:a]aresample=async=1:min_hard_comp=0.003:first_pts=0,asplit=2[v][k];[1:a]volume=%gdB[b];'
         '[b][k]sidechaincompress=threshold=0.02:ratio=%g:attack=40:release=600[bd];'
         '[v][bd]%samix=inputs=%d:normalize=0:duration=first,alimiter=limit=0.89:level=false,asplit=2[a][s]'
         ) % (level, ratio, '[2:a]' if cards else '', 3 if cards else 2)
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', lst, '-i', bed, *(['-i', cards] if cards else []), '-filter_complex', g,
                    '-map', '0:v', '-map', '[a]', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '320k', '-movflags', '+faststart', FILM,
                    '-map', '[s]', '-c:a', 'aac', '-b:a', '320k', SOUND], check=True)      # the sound alone: quick to measure
    print(FILM, os.path.getsize(FILM) // 10 ** 6, 'MB')


def check():
    import numpy as np

    def au(p, ss, t):
        return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(ss), '-t', str(t), '-i', p, '-vn', '-ac', '1', '-ar', '8000', '-f', 's16le', '-'],
                                            capture_output=True, check=True).stdout, '<i2').astype(float)
    ns = acts(); D = {n: dur(act(n)) for n in ns}
    print(f'acts {sum(D.values()):.2f} s, film {dur(FILM):.2f} s picture, {dur(FILM, "a"):.2f} s sound')
    pick = set(ns[1:-1:max(1, len(ns) // 7)]) | set(ns[-3:])
    starts = {n: sum(D[k] for k in ns if k < n) for n in ns}

    def sync(n):
        a, b = au(act(n), 5, 15), au(FILM, starts[n] + 4.5, 16)
        m = 2 ** 18; X = np.fft.rfft(b, m) * np.conj(np.fft.rfft(a, m)); X /= abs(X) + 1e-9
        ms = int(np.fft.irfft(X, m)[:8000].argmax()) / 8 - 500
        return f'act {n} at {starts[n]:.0f} s: voice {ms:+.0f} ms' + ('   <-- OUT OF SYNC' if abs(ms) > 60 else '')

    def loud():
        e = subprocess.run(['ffmpeg', '-nostats', '-i', SOUND if os.path.exists(SOUND) else FILM, '-vn', '-af', 'ebur128=peak=true', '-f', 'null', '-'], capture_output=True, text=True).stderr
        return f"loudness {re.findall(r'I:\s+(-?[\d.]+) LUFS', e)[-1]} LUFS (-17 to -15), peak {re.findall(r'Peak:\s+(-?[\d.]+)', e)[-1]} dBFS"
    with ThreadPoolExecutor(4) as pool:               # an even offset of about 26 ms is normal; a growing one is not
        jobs = [pool.submit(loud)] + [pool.submit(sync, n) for n in sorted(pick) if D[n] > 24]
        for j in jobs[1:] + jobs[:1]: print(j.result(), flush=True)


def copy(mb):
    k = int(float(mb) * 8000 / dur(FILM) - 270)
    out = os.path.join(F, 'film_copy.mp4')
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', FILM, '-c:v', 'libx264', '-preset', 'veryfast', '-b:v', f'{k}k', '-maxrate', f'{2 * k}k', '-bufsize', f'{4 * k}k',
                    '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', out], check=True)
    print(out, os.path.getsize(out) // 10 ** 6, 'MB')


if __name__ == '__main__':
    a = sys.argv[1:] or ['help']
    if a[0] == 'render': render(int(a[a.index('--jobs') + 1]) if '--jobs' in a else 4)
    elif a[0] == 'mix':
        opt = lambda k, d: float(a[a.index(k) + 1]) if k in a else d
        mix(a[1], a[2] if len(a) > 2 and not a[2].startswith('--') else None, opt('--bed', -1.5), opt('--ratio', 3))
    elif a[0] == 'check': check()
    elif a[0] == 'copy': copy(a[1])
    else: print(__doc__)
