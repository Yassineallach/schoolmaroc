"""The film's original score, synthesised in code (instruments: videos/oni/music_score.py; no samples).   python3 score.py act1
Its own voice, apart from « Les oni »: a lullaby of five notes on a soft plucked string, that never finishes until the last act; a low held
chord under the rooms, one far bell for a life that stops, and the big drum kept rare."""
import os, sys, importlib, wave, numpy as np
from scipy.signal import fftconvolve
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.append(HERE + '/../oni')
import music_score as M
from music_score import SR, flute, koto, odaiko, drone, wind, bell, lp
IN = [62, 63, 67, 69, 70, 74, 75]; YO = [62, 64, 67, 69, 71, 74, 76]
LULL = [(3, 1.), (4, .5), (3, .5), (2, 1.), (1, 1.)]                    # la, si bémol, la, sol, mi bémol: the lullaby stops before its last note (ré)
DARK = [[38, 45, 50], [34, 41, 46], [36, 43, 48], [33, 40, 45]]; WARM = [[38, 45, 50], [43, 50, 55], [40, 47, 52], [43, 50, 55]]
#        scale chords phrase lullaby(every, velocity) flute(every, velocity) bell drum level
MOODS = {'room': (IN, DARK, 8.6, (1, .15), (0, 0), 0, 0, -1.), 'dawn': (YO, WARM, 8.6, (2, .13), (1, .13), 0, 0, 0.), 'loss': (IN, DARK, 7.2, (0, 0), (2, .12), .20, .16, -1.), 'word': (IN, DARK, 6.5, (1, .17), (0, 0), 0, 0, 0.),
         'field': (YO, WARM, 8.6, (1, .14), (2, .14), 0, 0, 0.), 'home': (IN, WARM, 7.0, (1, .16), (0, 0), 0, 0, -.5), 'night': (IN, DARK, 8.4, (2, .12), (1, .13), 0, .14, -.5), 'door': (IN, DARK, 6.8, (1, .15), (0, 0), .18, 0, 0.)}
def section(mood, dur, seed):
    rng = M.rng = np.random.default_rng(seed); scale, chords, ph, (kn, kv), (fn, fv), bv, dv, gain = MOODS[mood]; ph = dur / max(1, round(dur / ph)); n = int((dur + 6) * SR); O = np.zeros((n, 2), np.float32)
    def add(x, at, pan=0., g=1.): i = int(at * SR); e = min(n, i + len(x)); O[i:e] += (x[:e - i] * g)[:, None] * np.float32([np.sqrt(.5 - pan / 2), np.sqrt(.5 + pan / 2)])
    add(wind(dur + 5), 0, -.4, .04); add(wind(dur + 5), 0, .4, .04)
    for i in range(max(1, round(dur / ph))):
        t = i * ph; ch = chords[i % 4]; add(drone(ch, ph + 3, a=1.8, r=3.), t, 0, .30)
        if dv: add(odaiko(dv), t, 0, .8)
        if bv and i % 2 == 0: add(bell(50, bv), t + .05, .2)
        if kn and i % kn == 0:
            q = t + ph * .16; b = ph * .15
            for k, d in LULL: add(koto(scale[k], kv * rng.uniform(.88, 1.05), 1.9, bend=.35 if scale[k] in (63, 70) else 0.), q, -.25 + .1 * k); q += d * b * rng.uniform(.97, 1.04)
        if fn and i % fn == fn - 1:
            q = t + ph * .30
            for j, k in enumerate((3, 5, 4)[:3]): d = ph * (.30 if j == 2 else .16); add(flute(scale[k], d, fv, bend=.6, fall=.4 if j == 2 else 0.), q, .2); q += d
    m = int(3. * SR); tt = np.arange(m) / SR; out = []
    for c, d in ((0, .013), (1, .019)): ir = rng.normal(0, 1, m) * np.exp(-tt / 1.0); ir[:int(d * SR)] = 0; ir /= np.sqrt((ir ** 2).sum()); out.append(lp(.55 * O[:, c] + .48 * fftconvolve(O[:, c], ir)[:n], 3200))
    a = np.stack(out, 1); a *= 10 ** ((-26 + gain) / 20) / np.sqrt((a[:int(dur * SR)] ** 2).mean()); f = int(1. * SR); a[:f] *= np.linspace(0, 1, f)[:, None] ** .7; f = int(5.5 * SR); a[-f:] *= np.linspace(1, 0, f)[:, None] ** 1.3; return a.astype(np.float32)
PLAN = {'act1': [(0, 0, 'room'), (2, 0, 'dawn'), (3, 0, 'loss'), (5, 0, 'field'), (6, 0, 'word'), (7, 0, 'word'), (7, 6.7, 'field'), (8, .7, 'home'), (10, 0, 'night'), (11, 0, 'door')],
        'act2': [(0, 0, 'room'), (13, 0, 'word'), (14, 0, 'night'), (16, 0, 'home'), (18, 0, 'room'), (19, 0, 'loss'), (20, 0, 'night'), (22, 0, 'loss'), (23, 0, 'night'), (23, 6.2, 'home')],
        'act3': [(0, 0, 'night'), (25, 0, 'loss'), (26, 0, 'dawn'), (26, 6.4, 'night'), (27, 0, 'home'), (28, 0, 'field'), (29, 0, 'word')],
        'act4': [(0, 0, 'word'), (31, 0, 'home'), (32, 0, 'night'), (32, 6.4, 'dawn'), (34, 0, 'field'), (35, 0, 'loss'), (36, 0, 'night'), (37, 0, 'home'), (37, 3.5, 'field'), (38, 0, 'door')],
        'act5': [(0, 0, 'home'), (40, 0, 'word'), (41, .8, 'room'), (42, 0, 'home'), (43, 0, 'loss'), (44, 0, 'dawn'), (45, 0, 'night'), (46, 0, 'loss')],
        'act6': [(0, 0, 'night'), (48, 0, 'loss'), (49, 0, 'word'), (50, 0, 'night'), (51, 0, 'door'), (52, 0, 'room'), (53, 0, 'dawn'), (54, 0, 'night'), (55, 0, 'home'), (56, 0, 'loss'), (57, 0, 'word')],
        'act7': [(0, 0, 'word'), (59, 0, 'loss'), (60, 0, 'night'), (61, 0, 'dawn'), (62, 0, 'loss'), (63, 0, 'field'), (64, 0, 'room'), (65, 0, 'home'), (66, 0, 'door')],
        'act8': [(0, 0, 'word'), (68, 0, 'home'), (69, 0, 'loss'), (70, 0, 'night'), (70, 4.5, 'dawn'), (72, 0, 'room'), (73, 0, 'word'), (74, 0, 'night'), (75, 0, 'door'), (76, 0, 'word'), (76, 6.3, 'dawn'), (77, 0, 'home'), (78, 0, 'loss'), (79, 0, 'door'), (80, 0, 'room')],
        'act9': [(0, 0, 'dawn'), (82, 0, 'loss'), (82, 4.8, 'home'), (83, 0, 'night'), (84, 4.7, 'word'), (85, 2.3, 'door'), (86, 0, 'dawn'), (87, 0, 'field')],
        'act10': [(0, 0, 'dawn'), (89, 0, 'home'), (89, 4.95, 'field'), (90, 0, 'dawn')]}
if __name__ == '__main__':
    name = sys.argv[1]; act = importlib.import_module(name); N = int(act.END * SR); bed = np.zeros((N, 2), np.float32); T = [act.A[c] + s if c else 0. for c, s, _ in PLAN[name]] + [act.END]
    for i, (_, _, mood) in enumerate(PLAN[name]): x = section(mood, T[i + 1] - T[i], 100 + i); j = int(T[i] * SR); x = x[:N - j]; bed[j:j + len(x)] += x
    os.makedirs(HERE + '/out/score', exist_ok=True); w = wave.open(f'{HERE}/out/score/{name}.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(bed, -1, 1) * 32767).astype('<i2').tobytes()); w.close(); print(name, 'music peak', round(float(np.abs(bed).max()), 2))
