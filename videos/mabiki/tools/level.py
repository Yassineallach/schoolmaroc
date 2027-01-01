"""How far the music and the noises sit under the voice, act by act (K-weighted, 0.4 s blocks), from film.py mix's stems.   python3 tools/level.py"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/..')
import numpy as np, film
from scipy.signal import lfilter
from film_sound import rd, SR
def kw(x): x = lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, .73248077421585], x, axis=0); return lfilter([1, -2, 1], [1, -1.99004745483398, .99007225036621], x, axis=0)
n = int(.4 * SR); P = []
for k in 'vms': x = kw(rd(f'{film.OUT}/stem_{k}.wav')); N = len(x) // n; P.append((x[:N * n] ** 2).sum(1).reshape(N, n).mean(1))
L = lambda q: float(-.691 + 10 * np.log10(q + 1e-12)); v, m, s = P; t = np.arange(len(v)) * .4; sp = np.array([L(q) for q in v]) > -35
for a in range(10):
    i = (t >= film.START[a]) & (t < film.START[a] + film.N[a] / 30); q, r = i & sp, i & ~sp; print(f'act {a + 1:2d}: voice {L(v[q].mean()):.1f}, music under it {L(v[q].mean()) - L(m[q].mean()):.1f} dB lower, music in the pauses {L(m[r].mean()):.1f}, noises {L(v[q].mean()) - L(s[q].mean()):.1f} dB lower')
