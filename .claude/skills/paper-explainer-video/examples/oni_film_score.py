"""The original score of « Les oni », synthesised in code (instruments: music_score.py, made for « Samouraïs »; no samples).

    python3 film_score.py excerpt 4 out/x.wav     # one act's bed alone
    python3 film_score.py bed out/score           # out/score/bed.wav, the whole film

One mood per turn of the story. « oni » is this film's own: slow heavy steps on the big drum, a low flute that growls and bends,
no zither. At Raikô's stroke (act 4) the drums stop dead, one last blow, and only the wind and the insects are left."""
import os, subprocess, sys, wave
import numpy as np
from scipy.signal import fftconvolve
import music_score as M
from music_score import SR, flute, koto, odaiko, drone, wind, insects, bell, chant, lp

HERE = os.path.dirname(os.path.abspath(__file__))
YO, IN = [62, 64, 67, 69, 71, 74, 76], [62, 63, 67, 69, 70, 74, 75]       # bright, and the « in » scale
W = {}                                                                     # word times, for the turns that fall inside a clip


def word(clip, w):
    import json
    W.update(W or json.load(open(os.path.join(HERE, 'timing', 'words.json'))))
    return next(x['s'] for x in W[str(clip)] if x['w'].lower().startswith(w))


# act: (first clip, last clip, [(clip where the mood starts, seconds into it, mood)...])
ACTS = {
    1: (1, 6, [(1, 0, 'shadow'), (6, 0, 'oni')]),
    2: (7, 19, [(7, 0, 'elegy'), (8, 0, 'temple'), (10, 0, 'oni'), (14, 0, 'shadow'), (16, 0, 'calm')]),
    3: (20, 32, [(20, 0, 'elegy'), (24, 0, 'shadow'), (27, 0, 'elegy'), (30, 0, 'oni')]),
    4: (33, 41, [(33, 0, 'war'), (35, 0, 'hunt'), (37, 0, 'war'), (37, 'tête', 'void'), (38, 'sa', 'oni'), (39, 0, 'elegy'), (40, 'mais', 'calm')]),
    5: (42, 45, [(42, 0, 'calm')]),
}
FIFTHS = [[38, 45, 50], [43, 50, 55], [40, 47, 52], [38, 45, 50]]
DARK = [[38, 45, 50], [34, 41, 46], [36, 43, 48], [33, 40, 45]]
MOODS = {
    #          scale chords  phrase s  koto (every n, notes, decay, vel)  flute (every n, vel)  drums (place, strength)          level
    'calm':   (YO, FIFTHS, 9.0, (1, 5, 1.5, 0.16), (3, 0.13), [], 0.0),
    'war':    (IN, DARK, 5.6, (2, 5, 0.8, 0.16), (4, 0.12), [(0, .42), (.25, .18), (.375, .18), (.5, .34), (.75, .20), (.875, .24)], 1.0),
    'hunt':   (IN, DARK, 6.4, (1, 4, 0.22, 0.17), (5, 0.10), [(0, .26), (.125, .16), (.5, .20)], 0.0),
    'shadow': (IN, DARK, 8.4, (1, 3, 0.35, 0.16), (3, 0.12), [(0, .15)], -0.5),
    'elegy':  (IN, DARK, 9.6, (2, 3, 2.0, 0.14), (2, 0.17), [], -0.5),
    'temple': (IN, DARK, 9.0, (3, 3, 1.8, 0.12), (4, 0.11), [], 0.0),
    'oni':    (IN, DARK, 6.8, (99, 3, 1.0, 0.0), (99, 0.0), [(0, .46), (.18, .26), (.5, .40), (.68, .22)], 0.5),
    'void':   (IN, DARK, 9.0, (99, 3, 1.0, 0.0), (99, 0.0), [], -7.0),
}
FIGS = [[0, 2, 3, 4, 3, 2], [4, 3, 2, 0, 2, 3], [2, 3, 5, 4, 3, 2], [0, 3, 2, 4, 3, 5], [5, 4, 3, 2, 3, 0]]
LINES = [[3, 4, 3, 2], [2, 3, 5], [5, 4, 3], [0, 2, 3], [4, 3, 2, 0]]
GROWL = [(50, 51), (50, 48), (55, 51), (51, 50)]


def clip_s(n):
    with wave.open(os.path.join(HERE, 'audio', f'{n}.wav')) as w:
        return w.getnframes() / w.getframerate()


def act_len(n):
    for f in (f'out/final/act{n}.mp4', f'out/draft/act{n}.mp4'):        # the finished picture decides; a draft until then
        r = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'stream=duration', '-select_streams', 'v', '-of', 'csv=p=0',
                            os.path.join(HERE, f)], capture_output=True, text=True).stdout.strip()
        if r:
            return float(r)
    sys.exit(f'act {n} is not drawn yet')


def section(mood, dur, seed, last=False):
    """One mood for dur seconds, plus a ringing tail (6 s; short when the story cuts it off)."""
    rng = M.rng = np.random.default_rng(seed)
    scale, chords, ph, (kn, kc, kd, kv), (fn, fv), drums, gain = MOODS[mood]
    ph = dur / max(1, round(dur / ph))              # whole phrases: every mood ends where the story turns
    n = int((dur + 6) * SR)
    L, R = np.zeros(n, np.float32), np.zeros(n, np.float32)

    def add(x, at, pan=0.0, g=1.0):
        s = int(at * SR); e = min(n, s + len(x))
        if s >= 0 and e > s:
            L[s:e] += (x[:e - s] * g * np.sqrt(.5 - pan / 2)).astype(np.float32)
            R[s:e] += (x[:e - s] * g * np.sqrt(.5 + pan / 2)).astype(np.float32)

    add(wind(dur + 5), 0, -.4, .05); add(wind(dur + 5), 0, .4, .05)
    if mood in ('shadow', 'void'):
        add(insects(dur + 3), 0, .5, .02)
    for i in range(max(1, round(dur / ph))):
        t = i * ph
        ch = chords[i % 4]
        if mood != 'void':
            add(drone(ch, ph + 3, a=1.8, r=3.0), t, 0, .30)
        for at, v in drums:
            if i % 4 != 3 or at < .5:              # every fourth phrase breathes
                add(odaiko(v * rng.uniform(.85, 1.1)), t + at * ph, rng.uniform(-.25, .25), .8)
        if mood == 'oni':                          # the ogre breathes: a low flute, bent hard, falling away
            a, b = GROWL[i % 4]
            add(flute(a, ph * .30, .20, bend=2.0), t + ph * .24, -.15)
            add(flute(b, ph * .30, .18, bend=1.0, fall=2.0), t + ph * .60, .15)
        if i % kn == 0 and kv:
            fig = FIGS[rng.integers(len(FIGS))][:kc]
            s0 = t + ph * rng.uniform(.18, .34)
            gap, pan = ph * .5 / kc, rng.uniform(-.45, .45)
            for j, k in enumerate(fig):
                add(koto(scale[k], kv * (1 - .09 * j), kd, bend=.4 if scale[k] in (63, 70, 75) else 0.), s0 + j * gap * rng.uniform(.96, 1.05), pan)
            if mood == 'war':
                for j in range(6):                 # a low plucked pulse
                    add(koto(ch[0] + 12, kv * .55, .35), t + j * ph / 6, .35)
        if i % fn == fn - 1:
            at = t + ph * .12
            line = LINES[rng.integers(len(LINES))]
            for j, k in enumerate(line):
                end = j == len(line) - 1
                d = ph * (.34 if end else .17)
                add(flute(scale[k], d, fv * rng.uniform(.9, 1.05), bend=.8, fall=.4 if mood == 'elegy' and end else 0.), at, .15)
                at += d * 1.02
        if mood == 'temple':
            if i % 2 == 0:
                add(chant(38 if i % 4 else 41, ph * .8, .15), t + ph * .1, -.1)
            if i % 4 == 0:
                add(bell(50, .20), t, .2)
    m = int(2.6 * SR); tt = np.arange(m) / SR
    out = []
    for x, d in ((L, .013), (R, .019)):
        ir = rng.normal(0, 1, m) * np.exp(-tt / .87); ir[:int(d * SR)] = 0; ir /= np.sqrt((ir ** 2).sum())
        out.append(lp(.6 * x + .42 * fftconvolve(x, ir)[:n], 3000))        # dark and soft under the voice
    a = np.stack(out, 1)
    a *= 10 ** ((-26 + gain) / 20) / np.sqrt((a[:int(dur * SR)] ** 2).mean())     # every mood at the same level
    if mood == 'void':                              # the stroke itself, dry and alone
        h = (odaiko(.30)[:, None] * [.71, .71]).astype(np.float32); a[:len(h)] += h[:len(a)]
    else:
        f = int(1.2 * SR); a[:f] *= np.linspace(0, 1, f)[:, None] ** .7
    f = int(.25 * SR) if last else int(5.5 * SR)
    if last:
        a = a[:int(dur * SR)]                       # cut dead
    a[-f:] *= np.linspace(1, 0, f)[:, None] ** 1.3
    return a.astype(np.float32)


def act_bed(n, length):
    a, b, moods = ACTS[n]
    off, x = {}, 0.0
    for c in range(a, b + 1):
        off[c] = x; x += clip_s(c)
    at = [off[c] + (word(c, w) if w else 0) for c, w, _ in moods] + [length]
    names = [m for _, _, m in moods] + ['']
    return [(s, section(m, e - s, 1000 * n + i, last=names[i + 1] == 'void')) for i, (m, s, e) in enumerate(zip(names, at, at[1:]))]


def save(path, a):
    with wave.open(path, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(a, -1, 1) * 32767).astype('<i2').tobytes())


if __name__ == '__main__':
    acts = [int(sys.argv[2])] if sys.argv[1] == 'excerpt' else [0] + sorted(ACTS)      # act 0, the intro, has its own sting
    lens = {n: act_len(n) for n in acts}
    N = int(sum(lens.values()) * SR); bed = np.zeros((N, 2), np.float32); t = 0.0
    for n in acts:
        for s, x in act_bed(n, lens[n]) if n else []:
            print(n, round(t + s, 2), f'{20 * np.log10(np.abs(x).max()):.1f} dB peak')
            i = int((t + s) * SR); x = x[:max(0, N - i)]; bed[i:i + len(x)] += x
        t += lens[n]
    f = int((1.5 if len(acts) == 1 else 4) * SR); bed[-f:] *= np.linspace(1, 0, f)[:, None]
    out = sys.argv[3] if sys.argv[1] == 'excerpt' else os.path.join(sys.argv[2], 'bed.wav')
    os.makedirs(os.path.dirname(out) or '.', exist_ok=True); save(out, bed); print('total', round(t, 2))
