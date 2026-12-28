"""The original score of the whole film « Samouraïs », synthesised in code (instruments: music_score.py).

    python film_score.py bed out/score        # out/score/bed.wav (goes under the voice) and out/score/cards.wav
    python film_score.py excerpt 28 out/x.wav # one act's bed alone

Two stems: the bed, one mood per part of the story (it leaves room at each chapter card), and the six
chapter-card cues, placed at the end of their acts' narration. tools/final_mix.sh lays both under the voice.
"""
import os, subprocess, sys, wave
import numpy as np
from scipy.signal import fftconvolve
import music_score as M
from music_score import SR, flute, koto, odaiko, drone, wind, insects, bell, chant, lp

HERE = os.path.dirname(os.path.abspath(__file__))
YO, IN = [62, 64, 67, 69, 71, 74, 76], [62, 63, 67, 69, 70, 74, 75]       # bright, and the « in » scale

# act: (first clip, last clip, [(clip where the mood starts, mood)...])
ACTS = {
    1: (1, 9, [(1, 'calm')]), 2: (10, 18, [(10, 'war'), (12, 'calm')]), 3: (19, 30, [(19, 'war')]),
    4: (31, 44, [(31, 'hero')]), 5: (45, 60, [(45, 'elegy')]),
    6: (61, 69, [(61, 'shadow')]), 7: (70, 78, [(70, 'shadow')]), 8: (79, 90, [(79, 'hunt')]),
    9: (91, 100, [(91, 'shadow')]), 10: (101, 108, [(101, 'shadow')]), 11: (109, 118, [(109, 'hunt')]),
    12: (119, 126, [(119, 'elegy')]),
    13: (127, 133, [(127, 'hero')]), 14: (134, 143, [(134, 'war')]), 15: (144, 153, [(144, 'hero')]),
    16: (154, 168, [(154, 'hero')]), 17: (169, 176, [(169, 'war')]), 18: (177, 190, [(177, 'calm')]),
    19: (191, 203, [(191, 'elegy')]), 20: (204, 214, [(204, 'hunt')]),
    21: (215, 227, [(215, 'temple')]), 22: (228, 237, [(228, 'temple')]), 23: (238, 244, [(238, 'war')]),
    24: (245, 256, [(245, 'hunt')]), 25: (257, 266, [(257, 'war')]), 26: (267, 274, [(267, 'elegy')]),
    27: (275, 290, [(275, 'hero')]), 28: (291, 302, [(291, 'hunt'), (294, 'war'), (299, 'calm')]),
    29: (303, 311, [(303, 'elegy')]), 30: (312, 315, [(312, 'calm')]),
}
CARDS = {5: 'card2', 12: 'card3', 18: 'card4', 20: 'card5', 23: 'card6', 26: 'card7'}
FIFTHS = [[38, 45, 50], [43, 50, 55], [40, 47, 52], [38, 45, 50]]
DARK = [[38, 45, 50], [34, 41, 46], [36, 43, 48], [33, 40, 45]]
# drum patterns: (place in the phrase 0..1, strength)
MOODS = {
    #          scale chords  phrase s  koto (every n, notes, decay, vel)  flute (every n, vel)  drums                                    level
    'calm':   (YO, FIFTHS, 9.0, (1, 5, 1.5, 0.16), (3, 0.13), [], 0.0),
    'hero':   (YO, FIFTHS, 7.2, (1, 6, 1.2, 0.17), (3, 0.14), [(0, .30), (.5, .16), (.75, .20)], 0.5),
    'war':    (IN, DARK, 5.6, (2, 5, 0.8, 0.16), (4, 0.12), [(0, .42), (.25, .18), (.375, .18), (.5, .34), (.75, .20), (.875, .24)], 1.0),
    'hunt':   (IN, DARK, 6.4, (1, 4, 0.22, 0.17), (5, 0.10), [(0, .26), (.125, .16), (.5, .20)], 0.0),
    'shadow': (IN, DARK, 8.4, (1, 3, 0.35, 0.16), (3, 0.12), [(0, .15)], -0.5),
    'elegy':  (IN, DARK, 9.6, (2, 3, 2.0, 0.14), (2, 0.17), [], -0.5),
    'temple': (IN, DARK, 9.0, (3, 3, 1.8, 0.12), (4, 0.11), [], 0.0),
}
FIGS = [[0, 2, 3, 4, 3, 2], [4, 3, 2, 0, 2, 3], [2, 3, 5, 4, 3, 2], [0, 3, 2, 4, 3, 5], [5, 4, 3, 2, 3, 0]]
LINES = [[3, 4, 3, 2], [2, 3, 5], [5, 4, 3], [0, 2, 3], [4, 3, 2, 0]]


def clip_s(n):
    with wave.open(os.path.join(HERE, 'audio', f'{n}.wav')) as w:
        return w.getnframes() / w.getframerate()


def act_len(n):
    for d in ('out/final', 'out'):                 # the finished picture decides; a draft until then
        f = os.path.join(HERE, d, f'act{n}.mp4')
        r = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'stream=duration', '-select_streams', 'v', '-of', 'csv=p=0', f], capture_output=True, text=True).stdout.strip()
        if r:
            return float(r)
    a, b, _ = ACTS[n]
    return sum(clip_s(c) for c in range(a, b + 1)) + 1.2 + (10 if n == 30 else 0)


def section(mood, dur, seed):
    """One mood for dur seconds, plus a ringing tail of 6 s."""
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
    if mood == 'shadow':
        add(insects(dur + 3), 0, .5, .02)
    for i in range(round(dur / ph)):
        t = i * ph
        ch = chords[i % 4]
        add(drone(ch, ph + 3, a=1.8, r=3.0), t, 0, .30)
        for at, v in drums:
            if i % 4 != 3 or at < .5:              # every fourth phrase breathes
                add(odaiko(v * rng.uniform(.85, 1.1)), t + at * ph, rng.uniform(-.25, .25), .8)
        if i % kn == 0:
            fig = FIGS[rng.integers(len(FIGS))][:kc]
            s0 = t + ph * rng.uniform(.18, .34)
            gap = ph * .5 / kc
            pan = rng.uniform(-.45, .45)
            for j, k in enumerate(fig):
                add(koto(scale[k], kv * (1 - .09 * j), kd, bend=.4 if scale[k] in (63, 70, 75) else 0.), s0 + j * gap * rng.uniform(.96, 1.05), pan)
            if mood == 'hero':
                add(koto(ch[0] + 12, kv * .9, 1.4), t, -pan)
            if mood == 'war':
                for j in range(6):                 # a low plucked pulse
                    add(koto(ch[0] + 12, kv * .55, .35), t + j * ph / 6, .35)
        if i % fn == fn - 1:
            line = LINES[rng.integers(len(LINES))]
            at = t + ph * .12
            for j, k in enumerate(line):
                d = ph * (.34 if j == len(line) - 1 else .17)
                add(flute(scale[k], d, fv * rng.uniform(.9, 1.05), bend=.8, fall=.4 if mood == 'elegy' and j == len(line) - 1 else 0.), at, .15)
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
    f = int(1.5 * SR); a[:f] *= np.linspace(0, 1, f)[:, None] ** .7
    f = int(5.5 * SR); a[-f:] *= np.linspace(1, 0, f)[:, None] ** 1.3
    return a.astype(np.float32)


def act_bed(n, length):
    """[(start in the act, audio)...]; before a chapter card the bed ends with the narration."""
    a, b, moods = ACTS[n]
    off, x = {}, 0.0
    for c in range(a, b + 1):
        off[c] = x; x += clip_s(c)
    end = x + .3 if n in CARDS else length
    starts = [off[c] for c, _ in moods] + [end]
    return [(s, section(m, e - s, 1000 * n + i)) for i, ((_, m), s, e) in enumerate(zip(moods, starts, starts[1:]))]


def save(path, a):
    with wave.open(path, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        for i in range(0, len(a), SR * 30):
            w.writeframes((np.clip(a[i:i + SR * 30], -1, 1) * 32767).astype('<i2').tobytes())


if __name__ == '__main__':
    if sys.argv[1] == 'excerpt':
        n = int(sys.argv[2]); d = act_len(n); a = np.zeros((int((d + 7) * SR), 2), np.float32)
        for s, x in act_bed(n, d):
            i = int(s * SR); x = x[:len(a) - i]; a[i:i + len(x)] += x
        save(sys.argv[3], a); print(n, d)
    else:
        os.makedirs(sys.argv[2], exist_ok=True)
        lens = {n: act_len(n) for n in range(31)}
        total = sum(lens.values()); N = int(total * SR)
        bed, cards = np.zeros((N, 2), np.float32), np.zeros((N, 2), np.float32)
        t = 0.0
        for n in range(31):
            if n:
                for s, x in act_bed(n, lens[n]):
                    i = int((t + s) * SR); x = x[:max(0, N - i)]; bed[i:i + len(x)] += x
                if n in CARDS:
                    M.rng = np.random.default_rng(1600)
                    a, b, _ = ACTS[n]
                    x = getattr(M, CARDS[n])().astype(np.float32)
                    i = int((t + sum(clip_s(c) for c in range(a, b + 1))) * SR); x = x[:max(0, N - i)]; cards[i:i + len(x)] += x
            print(n, round(t, 2), round(lens[n], 2), flush=True)
            t += lens[n]
        f = int(4 * SR); bed[-f:] *= np.linspace(1, 0, f)[:, None]
        save(sys.argv[2] + '/bed.wav', bed); save(sys.argv[2] + '/cards.wav', cards)
        print('total', total)
