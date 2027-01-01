"""The whole film: logo intro + acts 1-9 + the ending + end screen, one continuous score.   python3 film.py stems | bed | mix | endscreen | join
The music keeps the level of the approved acts: its own loudness, lowered to DUCK while the voice speaks."""
import os, sys, subprocess, wave, importlib
import numpy as np
from film_sound import HERE, SR, rd
OUT = HERE + '/out'; INTRO = 127; N = [2336, 2687, 1353, 2148, 1742, 2305, 1781, 2855, 1434, 951, 300]; TOT = INTRO + sum(N); DUCK = float(os.environ.get('DUCK', .38)); BED = float(os.environ.get('BED', 1.)); GAIN = float(os.environ.get('GAIN', 6.8))
START = [(INTRO + sum(N[:i])) / 30 for i in range(len(N))]; ff = lambda *a: subprocess.run(['ffmpeg', '-y', '-v', 'error', *a], check=True)
def put(f, x): w = wave.open(f, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x.clip(-.99, .99) * 32767).astype('<i2').tobytes()); w.close()
def one(a):
    import score; i, j, mood, d = a; return j, score.section(mood, d, 100 + i)
def bed():
    """Every act's own music, each passage ringing on into the next; the lullaby gets its last note when the last seedling turns green."""
    import score, music_score as M; from multiprocessing import Pool
    J, b = [], np.zeros((round((TOT / 30 + 8) * SR), 2), np.float32)
    for n in range(1, 11):
        act = importlib.import_module(f'act{n}'); P = score.PLAN[f'act{n}']; end = (N[n - 1] + (N[10] if n == 10 else 0)) / 30; T = [act.A[c] + s if c else 0. for c, s, _ in P] + [end]
        J += [(i, round((START[n - 1] + T[i]) * SR), m, T[i + 1] - T[i]) for i, (_, _, m) in enumerate(P)]
    with Pool(4) as p:
        for j, x in p.imap_unordered(one, J): x = x[:len(b) - j]; b[j:j + len(x)] += x
    a9 = importlib.import_module('act9'); x = np.repeat(M.koto(62, .17, 3.2)[:, None], 2, 1) * .16; j = round((START[8] + a9.A[87] + 4.75) * SR); b[j:j + len(x)] += x; put(OUT + '/score/film.wav', b); print('bed', round(len(b) / SR, 1), 's, peak', round(float(abs(b).max()), 2))
def mix():
    L = round(TOT / 30 * SR); v, s = np.zeros((L, 2), np.float32), np.zeros((L, 2), np.float32); k = int(1.1 * SR); f = np.linspace(1, 0, k)[:, None] ** 1.3; i0 = rd(f'{OUT}/act0.mp4', 0, INTRO / 30).copy() * .55; q = int(.3 * SR); i0[-q:] *= np.linspace(1, 0, q)[:, None]; s[:len(i0)] += i0
    for n in range(1, 11):
        z = np.load(f'{OUT}/act{n}_stems.npz'); i = round(START[n - 1] * SR); e = np.repeat(z['s'][:, None], 2, 1); e[-k:] *= f; m = min(len(e), L - i); v[i:i + m] += z['v'][:m]; s[i:i + m] += e[:m]
    m = rd(OUT + '/score/film.wav')[:L].copy() * BED; h = 480; e = np.abs(v).mean(1)[:L // h * h].reshape(-1, h).mean(1); e = np.convolve(e, np.ones(20) / 20, 'same'); e = np.clip(e / .018, 0, 1)
    from scipy.ndimage import maximum_filter1d, gaussian_filter1d
    e = gaussian_filter1d(maximum_filter1d(e, 55), 14); env = np.interp(np.arange(L) / h, np.arange(len(e)), e); m *= (1 - (1 - DUCK) * env)[:, None].astype(np.float32)      # held through the gaps between words, up again in the real pauses; a = round(INTRO / 30 * SR); m[:a] = 0
    for x, n in ((v, 'v'), (m, 'm'), (s, 's')): put(f'{OUT}/stem_{n}.wav', x)
    x = np.tanh(v + m + s); q = int(.6 * SR); x[-q:] *= np.linspace(1, 0, q)[:, None]; put(f'{OUT}/film_raw.wav', x); ff('-i', f'{OUT}/film_raw.wav', '-af', f'volume={GAIN}dB,alimiter=limit=0.76:level=false:attack=4:release=80', '-ar', '48000', '-c:a', 'pcm_s16le', f'{OUT}/film.wav'); os.remove(f'{OUT}/film_raw.wav')
def join():
    ff('-i', f'{OUT}/act0.mp4', '-frames:v', str(INTRO), '-an', '-vf', 'fade=t=out:st=3.83:d=0.38', '-r', '30', '-c:v', 'libx264', '-crf', '12', '-preset', 'medium', '-pix_fmt', 'yuv420p', f'{OUT}/intro.mp4')
    F = [f'{OUT}/{n}.mp4' for n in ['intro'] + [f'act{i}' for i in range(1, 11)] + ['end']]; n = len(F); M = [INTRO] + N
    g = ''.join(f'[{i}:v]trim=end_frame={M[i]},setpts=PTS-STARTPTS,setsar=1,fps=30,scale=in_color_matrix=bt601:out_color_matrix=bt709:flags=accurate_rnd+full_chroma_int,format=yuv420p[v{i}];' for i in range(n)) + ''.join(f'[v{i}]' for i in range(n)) + f'concat=n={n}:v=1:a=0[v]'
    ff(*sum((['-i', f] for f in F), []), '-i', f'{OUT}/film.wav', '-filter_complex', g, '-map', '[v]', '-map', f'{n}:a', '-c:v', 'libx264', '-crf', '14', '-preset', 'medium', '-maxrate', '45M', '-bufsize', '60M', '-pix_fmt', 'yuv420p', '-color_primaries', 'bt709', '-color_trc', 'bt709', '-colorspace', 'bt709', '-c:a', 'aac', '-b:a', '320k', '-movflags', '+faststart', f'{OUT}/film.tmp.mp4'); os.replace(f'{OUT}/film.tmp.mp4', f'{OUT}/film.mp4'); print('joined')
if __name__ == '__main__':
    w = sys.argv[1]
    if w == 'stems':
        P = [subprocess.Popen([sys.executable, f'{HERE}/act{n}_sound.py'], env={**os.environ, 'STEMS': '1'}) for n in map(int, sys.argv[2:])]; print([p.wait() for p in P])
    else: {'bed': bed, 'mix': mix, 'join': join}[w]()
