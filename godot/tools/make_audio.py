"""Synthesizes every sound in Wobble Rush: original music loops and sound effects.

Run: python3 tools/make_audio.py   (writes WAV files into assets/audio)
"""
import os
import wave

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
rng = np.random.default_rng(7)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def env(n, a=0.005, d=None, curve=4.0):
    t = np.arange(n) / SR
    a_n = max(1, int(a * SR))
    e = np.ones(n)
    e[:a_n] = np.linspace(0, 1, a_n)
    if d is None:
        d = n / SR
    e[a_n:] = np.exp(-curve * (t[a_n:] - a) / max(d, 1e-3))
    return e


def osc(freq, n, wave_='sine', phase=0.0):
    f = np.broadcast_to(np.asarray(freq, dtype=float), (n,))
    ph = np.cumsum(f) / SR + phase
    if wave_ == 'sine':
        return np.sin(2 * np.pi * ph)
    if wave_ == 'triangle':
        return 2 * np.abs(2 * (ph % 1) - 1) - 1
    if wave_ == 'square':
        return np.sign(np.sin(2 * np.pi * ph)) * 0.6
    if wave_ == 'saw':
        return (2 * (ph % 1) - 1) * 0.6
    raise ValueError(wave_)


def lowpass(x, cutoff):
    c = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    a = 1 - np.exp(-2 * np.pi * c / SR)
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def sweep(f0, f1, n):
    return f0 * (f1 / f0) ** (np.arange(n) / max(1, n - 1))


def noise(n):
    return rng.uniform(-1, 1, n)


def write(name, x, peak=0.9):
    x = np.asarray(x, dtype=float)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * peak
    data = (x * 32767).astype('<i2')
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print('wrote', name, f'{len(x) / SR:.2f}s')


# ---------------------------------------------------------------- music
# Original melodies as scale degrees; '-' is a rest. Eight steps per bar (eighth notes).
TRACKS = {
    'menu': dict(bpm=108, root=60, scale=[0, 2, 4, 5, 7, 9, 11], chords=[[0, 2, 4], [5, 7, 9], [3, 5, 7], [4, 6, 8]],
                 lead='0 - 2 4 - 4 2 - | 5 - 4 2 - 0 - - | 3 - 5 7 - 5 3 - | 4 - 2 1 - - - -',
                 drums='k-h-s-h-k-h-s-hh', lead_wave='triangle', swing=0.12),
    'race': dict(bpm=150, root=65, scale=[0, 2, 4, 5, 7, 9, 11], chords=[[0, 2, 4], [5, 7, 9], [3, 5, 7], [4, 6, 8]],
                 lead='4 4 - 2 4 - 7 - | 6 - 4 - 5 4 2 - | 3 3 - 5 7 - 5 3 | 4 - 6 - 8 - 7 - | 4 4 - 2 4 - 7 - | 9 - 8 7 6 - 4 - | 5 - 3 - 4 2 1 - | 0 - - - 7 - - -',
                 drums='k-hsk-hsk-hsk-ss', lead_wave='square', swing=0.0),
    'survival': dict(bpm=138, root=62, scale=[0, 2, 3, 5, 7, 8, 10], chords=[[0, 2, 4], [5, 7, 9], [6, 8, 10], [4, 6, 8]],
                     lead='0 - 4 - 3 2 0 - | 2 - 4 5 4 - 2 - | 5 - 4 - 3 - 2 3 | 4 - - 6 4 - - -',
                     drums='k-hsk-hhk-hsk-hs', lead_wave='saw', swing=0.0),
    'final': dict(bpm=160, root=57, scale=[0, 2, 3, 5, 7, 8, 11], chords=[[0, 2, 4], [3, 5, 7], [5, 7, 9], [4, 6, 8]],
                  lead='7 - 7 6 7 - 4 - | 5 - 5 4 5 - 2 - | 3 4 5 - 7 - 8 - | 7 - 6 - 4 - - - | 7 - 7 6 7 - 9 - | 8 - 7 - 5 - 4 - | 3 - 4 - 5 6 7 - | 7 - - - 0 - - -',
                  drums='k-hsk-hsk-hsk-ks', lead_wave='square', swing=0.0),
    'results': dict(bpm=120, root=67, scale=[0, 2, 4, 5, 7, 9, 11], chords=[[0, 2, 4], [3, 5, 7], [4, 6, 8], [0, 2, 4]],
                    lead='0 2 4 - 7 - 4 - | 5 - 7 - 9 - - - | 4 5 6 - 8 - 6 - | 7 - - - - - - -',
                    drums='k---s---k-k-s---', lead_wave='triangle', swing=0.1),
}


def add(buf, start, x):
    end = min(len(buf), start + len(x))
    if start < len(buf):
        buf[start:end] += x[: end - start]
    # wrap the tail to the loop start so loops are seamless
    if start + len(x) > len(buf):
        rest = x[len(buf) - start:]
        buf[: len(rest)] += rest


def render_track(name, d):
    bars = [b.split() for b in d['lead'].split('|')]
    steps = [s for b in bars for s in b]
    nbars = len(bars)
    # make the loop at least 8 bars by repeating the melody
    while nbars < 8:
        steps = steps + steps
        nbars *= 2
    step = 60 / d['bpm'] / 2
    total = int(len(steps) * step * SR)
    buf = np.zeros(total)
    scale = d['scale']

    def deg(x):
        o, i = divmod(x, 7)
        return d['root'] + scale[i] + 12 * o

    for s, tok in enumerate(steps):
        t0 = s * step
        if d['swing'] and s % 2:
            t0 += step * d['swing']
        i0 = int(t0 * SR)
        chord = d['chords'][(s // 8) % len(d['chords'])]
        if tok != '-':
            n = int(step * 1.7 * SR)
            f = midi(deg(int(tok)) + 12)
            vib = f * (1 + 0.006 * np.sin(2 * np.pi * 5.5 * np.arange(n) / SR))
            x = osc(vib, n, d['lead_wave']) * env(n, 0.008, step * 1.7, 3.5)
            if d['lead_wave'] != 'triangle':
                x = lowpass(x, 2600)
            add(buf, i0, x * 0.22)
        if s % 2 == 0:
            n = int(step * 0.95 * SR)
            f = midi(deg(chord[0]) - 24 + (7 if s % 4 == 2 else 0))
            add(buf, i0, osc(f, n, 'triangle') * env(n, 0.005, step, 3) * 0.5)
        if s % 4 == 2:
            n = int(step * 0.8 * SR)
            for c in chord:
                add(buf, i0, lowpass(osc(midi(deg(c)), n, 'square'), 1500) * env(n, 0.004, step * 0.8, 4) * 0.07)
        pat = d['drums']
        for k, ch in enumerate((pat[(s * 2) % len(pat)], pat[(s * 2 + 1) % len(pat)])):
            ii = i0 + int(k * step / 2 * SR)
            if ch == 'k':
                n = int(0.2 * SR)
                add(buf, ii, osc(sweep(150, 45, n), n) * env(n, 0.002, 0.18, 5) * 0.9)
            elif ch == 's':
                n = int(0.16 * SR)
                x = noise(n)
                x = highpass(lowpass(x, 3500), 900)
                add(buf, ii, x * env(n, 0.001, 0.14, 5) * 0.55)
            elif ch == 'h':
                n = int(0.05 * SR)
                add(buf, ii, highpass(noise(n), 6000) * env(n, 0.001, 0.045, 5) * 0.25)
    write('music_' + name, buf, 0.8)


# ---------------------------------------------------------------- sfx
def tone(f0, f1, dur, wave_='sine', vol=1.0, a=0.004, curve=4.0):
    n = int(dur * SR)
    return osc(sweep(f0, f1, n) if f1 else f0, n, wave_) * env(n, a, dur, curve) * vol


def nburst(dur, lp=None, hp=None, curve=4.0, vol=1.0):
    n = int(dur * SR)
    x = noise(n)
    if lp is not None:
        x = lowpass(x, lp)
    if hp is not None:
        x = highpass(x, hp)
    return x * env(n, 0.001, dur, curve) * vol


def mix(*parts):
    n = max(len(p[1]) + int(p[0] * SR) for p in parts)
    out = np.zeros(n)
    for start, x in parts:
        i = int(start * SR)
        out[i:i + len(x)] += x
    return out


def sfx():
    write('jump', tone(260, 720, 0.17, 'sine'))
    write('land', mix((0, tone(140, 55, 0.13, 'sine')), (0, nburst(0.09, lp=900, vol=0.4))))
    write('bounce', mix((0, tone(180, 980, 0.33)), (0.04, tone(360, 1400, 0.26, 'triangle', 0.5))))
    write('dive', nburst(0.28, lp=sweep(800, 3000, int(0.28 * SR)), hp=400, curve=3))
    write('hit', mix((0, lowpass(tone(220, 70, 0.2, 'square'), 1500)), (0, nburst(0.13, lp=sweep(2400, 300, int(0.13 * SR)), vol=0.8))))
    write('grab', tone(520, 380, 0.09, 'triangle'))
    write('splash', mix((0, nburst(0.55, lp=sweep(2600, 300, int(0.55 * SR)), curve=3)), (0, tone(600, 120, 0.3, 'sine', 0.35))))
    write('beep', lowpass(tone(660, None, 0.2, 'square', curve=2), 2500))
    write('go', mix((0, lowpass(tone(990, None, 0.5, 'square', curve=2.5), 3000)), (0, tone(1320, None, 0.5, 'triangle', 0.6, curve=2.5))))
    write('qualify', mix(*[(i * 0.07, tone(midi(72 + n), None, 0.38, 'triangle', curve=3)) for i, n in enumerate([0, 4, 7, 12, 16])]))
    write('ding', tone(1320, None, 0.18, 'sine', curve=5))
    write('eliminated', mix(*[(i * 0.28, lowpass(tone(midi(60 + n), midi(60 + n) * (0.8 if i == 3 else 0.98), 0.9 if i == 3 else 0.27, 'saw', curve=2.5), 1200)) for i, n in enumerate([0, -1, -2, -4])]))
    seq = [0, 4, 7, 12, 7, 12, 16, 19, 24]
    parts = [(i * 0.11, lowpass(tone(midi(67 + n), None, 1.2 if i == len(seq) - 1 else 0.21, 'square', curve=2.5), 3500)) for i, n in enumerate(seq)]
    parts += [(1.0, tone(midi(55 + n), None, 1.5, 'triangle', 0.7, curve=2)) for n in (0, 4, 7)]
    write('victory', mix(*parts))
    write('click', tone(880, 1200, 0.06, 'triangle'))
    write('whoosh', nburst(0.4, lp=sweep(500, 3200, int(0.4 * SR)), hp=300, curve=2.5))
    write('pop', tone(400, 1200, 0.1, 'sine'))
    write('unlock', mix(*[(i * 0.09, tone(midi(76 + n), None, 0.45, 'triangle', curve=3)) for i, n in enumerate([0, 7, 12, 19])]))
    write('crack', lowpass(tone(900, 500, 0.07, 'square'), 2000))
    write('whistle', mix((0, tone(2100, 2300, 0.18, 'sine', curve=1)), (0.22, tone(2100, 1900, 0.4, 'sine', curve=2))))


if __name__ == '__main__':
    for k, v in TRACKS.items():
        render_track(k, v)
    sfx()
