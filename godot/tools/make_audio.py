"""Synthesizes every sound in Wobble Rush: original stereo music loops, sound effects, voices and crowd.

Run: python3 tools/make_audio.py            everything (needs numpy, scipy and ffmpeg)
     python3 tools/make_audio.py menu sfx   only these parts
Music is written to assets/audio as OGG, effects as WAV.
"""
import functools
import multiprocessing as mp
import os
import subprocess
import sys
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100
OUT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio'))
rng = np.random.default_rng(11)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def N(sec):
    return max(1, int(sec * SR))


def T(n):
    return np.arange(n) / SR


def env(n, a=0.004, decay=0.2, hold=0.0, rel=0.01):
    """Attack, hold, exponential decay, and a short fade so nothing clicks."""
    t = T(n)
    e = np.minimum(1.0, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a - hold) / max(decay, 1e-4))
    r = min(n, N(rel))
    e[-r:] *= np.linspace(1, 0, r)
    return e


def osc(f, n, kind='sine', phase=0.0):
    f = np.broadcast_to(np.asarray(f, float), (n,))
    p = np.cumsum(f) / SR + phase
    if kind == 'sine':
        return np.sin(2 * np.pi * p)
    if kind == 'tri':
        return 2 * np.abs(2 * (p % 1) - 1) - 1
    dt = f / SR
    ph = p % 1

    def blep(x):
        y = np.zeros(n)
        lo = x < dt
        q = x[lo] / dt[lo]
        y[lo] = q + q - q * q - 1
        hi = x > 1 - dt
        q = (x[hi] - 1) / dt[hi]
        y[hi] = q * q + q + q + 1
        return y
    saw = 2 * ph - 1 - blep(ph)
    if kind == 'saw':
        return saw * 0.7
    ph2 = (ph + 0.5) % 1
    return (saw - (2 * ph2 - 1 - blep(ph2))) * 0.6      # square


def filt(x, kind, fc, order=2):
    fc = np.clip(np.asarray(fc, float) / (SR / 2), 1e-4, 0.98)
    return sosfilt(butter(order, fc, kind, output='sos'), x)


def lp(x, fc, o=2):
    return filt(x, 'low', fc, o)


def hp(x, fc, o=2):
    return filt(x, 'high', fc, o)


def bp(x, a, b, o=1):
    return filt(x, 'band', [a, b], o)


def sweep_lp(x, f0, f1, curve=5.0):
    """Falling low-pass: a crossfade between a bright and a dark copy."""
    k = np.exp(-curve * np.linspace(0, 1, len(x)))
    return lp(x, f0) * k + lp(x, f1) * (1 - k)


def glide(f0, f1, n, curve=1.0):
    return f0 * (f1 / f0) ** (np.linspace(0, 1, n) ** curve)


def noise(n):
    return rng.uniform(-1, 1, n)


def mix(*parts):
    n = max(len(x) + int(t * SR) for t, x in parts)
    out = np.zeros(n)
    for t, x in parts:
        i = int(t * SR)
        out[i:i + len(x)] += x
    return out


# ================================================================ instruments

@functools.lru_cache(maxsize=None)
def slap(note, dur, pop=False, ghost=False):
    """Plucked string with a thumb click: the backbone of every track."""
    n = N(min(dur, 0.7) + 0.05)
    f = midi(note)
    period = SR / f
    k = int(period)
    frac = period - k
    r = np.random.default_rng(int(note * 7 + pop * 3 + ghost))
    ex = np.zeros(n)
    burst = r.uniform(-1, 1, k)
    ex[:k] = lfilter([1], [1, -0.35], burst) if not pop else burst
    g = 0.86 if ghost else (0.988 if pop else 0.993)
    a = np.zeros(k + 2)
    a[0] = 1
    a[k] = -g * (1 - frac * 0.5)
    a[k + 1] = -g * frac * 0.5
    s = lfilter([1], a, ex)
    s = lp(s, 5200 if pop else 2600)
    body = osc(f, n, 'sine') * 0.9 + osc(f * 2, n, 'sine') * 0.25
    click = hp(r.uniform(-1, 1, n), 2500) * np.exp(-T(n) / 0.006)
    x = s / (np.max(np.abs(s)) + 1e-9) * (0.8 if pop else 0.55) + body * (0.25 if pop else 0.7) * (0.0 if ghost else 1.0) + click * (0.55 if pop else 0.3)
    return np.tanh(1.5 * x * env(n, 0.002, dur * 0.7 if not ghost else 0.03, dur * 0.3 if not ghost else 0, 0.02))


@functools.lru_cache(maxsize=None)
def bulb(note, dur, prev=None):
    """Soft round lead: a sine with a little body, a scoop into the note and late vibrato."""
    n = N(dur + 0.12)
    t = T(n)
    f = midi(note)
    start = midi(prev) if prev is not None else f * 0.94
    k = np.exp(-t / 0.018)
    fr = f * (1 - k) + start * k
    fr = fr * (1 + 0.007 * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - 0.16) / 0.15, 0, 1))
    x = osc(fr, n) + 0.32 * osc(fr * 2, n) + 0.14 * osc(fr * 3, n) + 0.35 * lp(osc(fr, n, 'square'), 2200)
    return np.tanh(1.2 * x) * env(n, 0.008, 0.55, dur * 0.75, 0.09)


@functools.lru_cache(maxsize=None)
def honk(note, dur):
    """Cheeky brass: saw with an opening filter."""
    n = N(dur + 0.08)
    f = midi(note) * (1 - 0.03 * np.exp(-T(n) / 0.02))
    x = osc(f, n, 'saw') + osc(f * 1.006, n, 'saw', 0.3)
    o = np.clip(T(n) / 0.05, 0, 1) * np.exp(-T(n) / 0.35)
    x = lp(x, 900) * (1 - o) + lp(x, 3800) * o
    return x * env(n, 0.012, 0.3, dur * 0.7, 0.05)


@functools.lru_cache(maxsize=None)
def mallet(note):
    n = N(0.42)
    f = midi(note)
    t = T(n)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.14) + 0.35 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t / 0.035)
    return (x + 0.12 * hp(np.random.default_rng(note).uniform(-1, 1, n), 3000) * np.exp(-t / 0.004)) * env(n, 0.001, 9)


@functools.lru_cache(maxsize=None)
def stab(notes, dur, bright=2600):
    n = N(dur + 0.06)
    x = np.zeros((2, n))
    for i, m in enumerate(notes):
        for ch, det in ((0, 0.996), (1, 1.004)):
            x[ch] += osc(midi(m) * det, n, 'saw', i * 0.21) + 0.6 * osc(midi(m) / det, n, 'square', i * 0.37)
    e = env(n, 0.004, dur * 0.6, dur * 0.2, 0.03)
    return np.stack([sweep_lp(c, bright * 1.8, bright * 0.5, 4) * e for c in x]) / len(notes)


@functools.lru_cache(maxsize=None)
def pad(notes, dur):
    n = N(dur + 0.25)
    x = np.zeros((2, n))
    for i, m in enumerate(notes):
        for ch, d in ((0, 0.994), (0, 1.003), (1, 0.997), (1, 1.006)):
            x[ch] += osc(midi(m) * d, n, 'saw', i * 0.17 + d)
    e = np.minimum(1, T(n) / 0.12) * np.minimum(1, (n - np.arange(n)) / N(0.25))
    return np.stack([lp(c, 1100) * e for c in x]) / len(notes)


@functools.lru_cache(maxsize=None)
def organ(note, dur):
    """Steam organ of a merry-go-round: open pipes in octaves, a puff of air at the start and a fast flutter."""
    n = N(dur + 0.09)
    t = T(n)
    f = midi(note) * (1 - 0.02 * np.exp(-t / 0.018)) * (1 + 0.004 * np.sin(2 * np.pi * 6.4 * t))
    x = np.zeros(n)
    for k, v, det in ((1, 1.0, 1.0), (1, 0.5, 1.006), (2, 0.55, 0.998), (3, 0.16, 1.0), (4, 0.24, 1.003)):
        x += v * osc(f * k * det, n, phase=k * 0.13)
    chiff = bp(np.random.default_rng(note).uniform(-1, 1, n), midi(note) * 1.6, min(midi(note) * 5, 12000)) * np.exp(-t / 0.022)
    return (x * 0.5 * (1 + 0.14 * np.sin(2 * np.pi * 6.4 * t)) + 1.3 * chiff) * env(n, 0.012, 1.2, dur * 0.8, 0.06)


@functools.lru_cache(maxsize=None)
def glock(note):
    """Little steel bars, struck with something hard."""
    n = N(1.0)
    f = midi(note)
    t = T(n)
    x = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.30)
    for k, v, d in ((2.0, 0.22, 0.2), (2.76, 0.30, 0.085), (5.40, 0.20, 0.035), (8.93, 0.08, 0.014)):
        if f * k < 17000:
            x += v * np.sin(2 * np.pi * f * k * t) * np.exp(-t / d)
    return x * env(n, 0.0008, 9)


@functools.lru_cache(maxsize=None)
def reeds(notes, dur):
    """Squeeze box: three reeds per note that beat against each other."""
    n = N(dur + 0.07)
    x = np.zeros((2, n))
    for i, m in enumerate(notes):
        for ch in (0, 1):
            for det, v in ((0.9945, 0.8), (1.0, 1.0), (1.0062, 0.8)):
                x[ch] += v * osc(midi(m) * (det if ch else 2 - det), n, 'saw', i * 0.27 + det)
    e = np.minimum(1, T(n) / 0.02) * env(n, 0.004, dur * 1.2, dur * 0.5, 0.04)
    return np.stack([hp(lp(c, 3000), 260) * e for c in x]) / len(notes) * 0.62


def _drums():
    r = np.random.default_rng(5)

    def nz(n):
        return r.uniform(-1, 1, n)
    d = {}
    n = N(0.3)
    d['k'] = np.tanh(2.2 * osc(48 + 150 * np.exp(-T(n) / 0.022), n) * env(n, 0.001, 0.1, 0.03)) + 0.3 * hp(nz(n), 3000) * np.exp(-T(n) / 0.003)
    n = N(0.24)
    body = osc(190 + 90 * np.exp(-T(n) / 0.012), n) * env(n, 0.001, 0.055)
    d['s'] = np.tanh(1.8 * (body * 0.8 + bp(nz(n), 900, 9000) * env(n, 0.001, 0.075, 0.012) * 1.1))
    d['g'] = d['s'][: N(0.11)] * env(N(0.11), 0.001, 0.03) * 0.32                      # ghost note
    n = N(0.05)
    d['h'] = hp(nz(n), 7500, 4) * env(n, 0.001, 0.014) * 0.55
    n = N(0.26)
    d['o'] = hp(nz(n), 6500, 4) * env(n, 0.001, 0.09) * 0.5
    n = N(0.2)
    d['c'] = sum(np.roll(bp(nz(n), 900, 4200) * env(n, 0.001, 0.012 if i < 3 else 0.07), N(0.011) * i) for i in range(4)) * 0.8
    n = N(0.32)
    for key, f in (('t', 170), ('u', 125)):
        d[key] = np.tanh(1.6 * osc(f * (0.75 + 0.7 * np.exp(-T(n) / 0.03)), n) * env(n, 0.001, 0.11))
    n = N(1.6)
    d['x'] = hp(nz(n), 4200, 2) * env(n, 0.001, 0.42) * 0.55                           # crash
    # ---- the toy box
    n = N(0.17)
    q = glide(900, 1750, n, 0.5) * (1 + 0.05 * np.sin(2 * np.pi * 34 * T(n)))
    d['q'] = bp(osc(q, n, 'square'), 900, 5000) * env(n, 0.012, 0.09, 0.03, 0.03) * 0.8          # squeaky toy
    n = N(0.13)
    d['w'] = (osc(880, n) + 0.5 * osc(1390, n)) * env(n, 0.001, 0.022)                 # wood block
    d['v'] = (osc(620, n) + 0.5 * osc(980, n)) * env(n, 0.001, 0.026)
    n = N(0.24)
    d['b'] = osc(150 + 260 * np.abs(np.sin(2 * np.pi * 13 * T(n))) * np.exp(-T(n) / 0.12), n, 'tri') * env(n, 0.002, 0.09, 0.03)   # spring
    n = N(0.09)
    d['p'] = osc(glide(320, 1500, n), n) * env(n, 0.001, 0.03)                         # cork pop
    n = N(0.3)
    rub = 420 + 330 * np.sin(2 * np.pi * 3.1 * T(n)) + 120 * lp(nz(n), 40) * 8
    d['r'] = bp(osc(np.clip(rub, 120, 1500), n, 'saw'), 500, 3800) * env(n, 0.05, 0.12, 0.06, 0.08) * 0.6      # balloon rub
    n = N(0.07)
    d['j'] = hp(nz(n), 5200, 2) * env(n, 0.018, 0.018) * 0.5                           # shaker
    n = N(0.2)
    d['i'] = sum(osc(q, n, phase=q * 0.01) for q in (4310, 5230, 6120, 7390, 8210)) * 0.16 * env(n, 0.004, 0.05) * (1 + 0.5 * np.sin(2 * np.pi * 31 * T(n))) + hp(nz(n), 8000) * env(n, 0.004, 0.02) * 0.15   # sleigh bells
    n = N(0.7)
    d['y'] = (osc(4180, n) + 0.6 * osc(6920, n) + 0.3 * osc(9730, n)) * env(n, 0.001, 0.22) * 0.4   # triangle
    return d


DR = _drums()
DRUM_PAN = {'h': 0.22, 'o': 0.22, 'j': -0.35, 'q': -0.45, 'w': 0.45, 'v': -0.3, 'b': 0.35, 'p': -0.2, 'r': 0.4, 't': -0.25, 'u': 0.3, 'c': 0.05, 'i': -0.4, 'y': 0.45}
DRUM_VOL = {'k': 0.95, 's': 0.72, 'g': 0.7, 'h': 0.5, 'o': 0.45, 'c': 0.5, 't': 0.6, 'u': 0.65, 'x': 0.5, 'q': 0.3, 'w': 0.3, 'v': 0.3, 'b': 0.36, 'p': 0.36, 'r': 0.32, 'j': 0.4, 'i': 0.42, 'y': 0.2}

# ================================================================ songs
# Everything below is written for this game. A bar has 16 steps.
#   drums, toys : one letter per step ('.' = nothing), several lines play together
#   bass        : R root, O octave pop, 5 fifth, 7 seventh, 3 third, x muted, a step below the next root
#   lead        : 8 tokens per bar: scale degree, '-' holds, '.' rests, 'a,b' two sixteenths
#   sections    : (bars, key lift in semitones, options)

MAJ, MIX, DOR, HAR = [0, 2, 4, 5, 7, 9, 11], [0, 2, 4, 5, 7, 9, 10], [0, 2, 3, 5, 7, 9, 10], [0, 2, 3, 5, 7, 8, 11]

SONGS = {
    'menu': dict(
        bpm=114, root=53, scale=MIX, swing=0.16, lead='bulb', chords=[0, 0, 3, 3, 5, 4, 3, 4],
        bass=['R..xO.R..xR.5.O.', 'R..xO.R.7.O.x.a.'],
        drums=['k...s..g.kk.s..g', 'h.h.h.o.h.h.h.o.'], alt=['k..ks..g.gk.s.gg', 'h.hhh.o.h.hhh.o.'],
        toys=['..............q.', '....w.v.....w...', '......p.........'],
        a='4 - . 2 4 . 6 4 | . 2 0 - . . . . | 5 - . 3 5 . 7 5 | . 4 2 - . . . . | 4 - . 2 4 . 6 4 | . 8 7 - 6 - 4 - | 5 4 3 . 5 4 3 . | 1 - 3 - 4 - . .',
        b='7 - - 6 . 4 . . | 7 - - 9 . 7 . . | 8 - - 7 . 5 . . | 5,6 7 . 5 3 - . . | 7 - - 6 . 4 . . | 6 - - 8 . 6 . . | 5 . 5 . 6 . 6 . | 8 - - - . . . .',
        sections=[(8, 0, 'a'), (8, 0, 'b stab'), (8, 2, 'a mallet alt'), (4, 2, 'break'), (8, 3, 'b mallet stab alt'), (4, 0, 'break turn')]),
    'race': dict(
        bpm=158, root=55, scale=MAJ, swing=0.0, lead='bulb', chords=[0, 5, 3, 4, 0, 2, 3, 4],
        bass=['R.R.O.R.R.xRO.5.', 'R.R.O.R.5.xRO.a.'],
        drums=['k..gs..k.kk.s..g', 'h.h.h.h.h.h.h.o.'], alt=['k.kgs.gk.gk.s.kg', 'hhh.hhh.hhh.hho.'],
        toys=['..w...w...w.w...', '..............b.'],
        a='0 2 4 . 7 . 4 - | . 5 . 4 5 - . . | 3 5 7 . 10 . 7 - | . 8 . 7 6 - 4 - | 0 2 4 . 7 . 9 - | . 8 . 6 4 - . . | 5 . 5 7 . 5 3 . | 4 - 6 - 8 - - .',
        b='9 - 9 8 . 7 . 8 | 9 - - . 7 - 5 . | 7 - 7 5 . 3 . 5 | 6 - - . 4 - 6 . | 7 - 7 8 . 9 . 7 | 11 - - . 9 - 8 . | 7 5 3 5 7 5 3 5 | 8 . 8 . 8 - - .',
        sections=[(8, 0, 'a'), (8, 0, 'b stab mallet'), (8, 3, 'a stab alt'), (4, 3, 'break'), (8, 5, 'b stab mallet alt'), (4, 0, 'break turn')]),
    'bounce': dict(
        bpm=146, root=50, scale=MIX, swing=0.1, lead='honk', chords=[0, 6, 3, 0, 0, 6, 3, 4],
        bass=['R.xRO..R.xR.O.7.', 'R.xRO..5.xR.O.a.'],
        drums=['k.g.s.k.gkk.s.g.', '..h...h...h...h.'], alt=['k.gks.k.gkk.s.gg', 'h.h.h.h.h.h.h.o.'],
        toys=['q.......q.......', '....p.......p.p.', '..j...j...j...j.'],
        a='0 . 0 2 . 4 . 2 | 1 . 1 3 . 6 . . | 5 . 5 3 . 5 . 7 | 4 - . 2 0 - . . | 0 . 0 2 . 4 . 7 | 8 . 8 6 . 8 . . | 7 . 5 . 3 . 5 . | 4 - 6 - 8 . . .',
        b='7 - 4 - 7 - 9 - | 8 - 6 - 3 - . . | 7 - 5 - 7 - 10 - | 9 - 7 - 4 - . . | 7 - 4 - 7 - 9 - | 10 - 8 - 6 - . . | 5,6 7 5,6 7 . 5 3 . | 6 - 8 - 8 . . .',
        sections=[(8, 0, 'a'), (8, 0, 'b mallet'), (8, 2, 'a stab alt'), (4, 2, 'break'), (8, 4, 'b mallet stab alt'), (4, 0, 'break turn')]),
    'survival': dict(
        bpm=138, root=52, scale=DOR, swing=0.0, lead='bulb', chords=[0, 0, 3, 3, 5, 6, 0, 4],
        bass=['R.x.R.O.x.R.7.R.', 'R.x.R.O.x.5.7.a.'],
        drums=['k.....s.k.k...s.', 'j.j.j.j.j.j.j.j.'], alt=['k..g..s.kgk...sg', 'jhj.jhj.jhj.jho.'],
        toys=['w..w..w.w..w..w.', '..............r.', '........p.......'],
        a='0 . . 2 . 0 4 . | . 3 . 2 0 . . . | 3 . . 5 . 3 7 . | . 6 . 5 3 . . . | 5 . . 7 . 5 9 . | . 8 . 6 8 . . . | 7 . 4 . 2 . 4 . | 1 - 3 - 4 - . .',
        b='7 - - 8 7 - 4 . | 7 - - 9 8 - 7 . | 7 - - 8 10 - 7 . | 5 - - 7 5 - 3 . | 9 - - 7 5 - 7 . | 8 - - 6 8 - 10 . | 11 - 9 - 7 - 4 - | 6 - 4 - 1 - . .',
        sections=[(8, 0, 'a'), (8, 0, 'b mallet'), (8, 2, 'a stab alt'), (4, 2, 'break'), (8, 3, 'b stab mallet alt'), (4, 0, 'break turn')]),
    'final': dict(
        bpm=170, root=57, scale=HAR, swing=0.0, lead='honk', chords=[0, 5, 3, 4, 0, 5, 3, 4],
        bass=['R.RxO.R.RxR.O.R.', 'R.RxO.R.5x5.O.a.'],
        drums=['k..ks..g.gk.s..k', 'h.h.h.h.h.h.h.h.'], alt=['k.gks.gk.gk.sgkg', 'hhhohhhohhhohhho'],
        toys=['............w.w.', '....q...........'],
        a='7 . 7 6 7 . 4 . | 5 - 7 - 9 - . . | 10 . 9 . 7 . 5 . | 6 - 4 - 6 - 8 . | 7 . 7 6 7 . 9 . | 12 - 11 - 9 - . . | 10 9 7 . 9 7 5 . | 6 . 8 . 11 - - .',
        b='11 - - 9 . 7 . 9 | 9 - - 7 . 5 . . | 10 - - 9 . 7 . 10 | 11 - - - 8 - . . | 11 - - 9 . 7 . 11 | 12 - - 11 . 9 . . | 10 . 10 . 9 . 9 . | 8 - 6 - 4 - 6 -',
        sections=[(8, 0, 'a stab'), (8, 0, 'b mallet stab'), (8, 2, 'a stab alt'), (4, 2, 'break'), (8, 3, 'b mallet stab alt'), (4, 0, 'break turn')]),
    'results': dict(
        bpm=102, root=58, scale=MAJ, swing=0.2, lead='mallet', chords=[0, 5, 1, 4, 2, 5, 3, 4],
        bass=['R...x.O.R..x5.O.', 'R...x.O.5..x5.a.'],
        drums=['k.....g.k.....g.', '....c.......c...', 'j.jjj.jjj.jjj.jj'], alt=['k..g..g.k.k...g.', '....s.......s...', 'j.jjj.jjj.jjj.jj'],
        toys=['......p.......p.', '..w.......w.....'],
        a='4 . 2 4 . 7 . . | 5 . 4 5 . 9 . . | 8 . 5 3 . 5 . . | 4 - 6 - . . . . | 6 . 4 6 . 8 . . | 7 . 5 7 . 9 . . | 10 . 9 . 7 . 5 . | 6 - 8 - - . . .',
        b='7 - 9 - 7 . 4 . | 7 - 9 - 12 . 9 . | 8 - 10 - 8 . 5 . | 6 - 8 - 4 . . . | 9 - 8 - 6 . 4 . | 9 - 7 - 5 . 7 . | 7 5 3 5 7 . 10 . | 8 - - - . . . .',
        sections=[(8, 0, 'a'), (8, 0, 'b'), (8, 2, 'a stab alt')]),
    # ---- Moonlight Funfair: steam organ and an oom-pah that trips over its own feet
    'race_fair': dict(
        bpm=152, root=53, scale=MAJ, swing=0.22, lead='organ', stab='organ', chords=[0, 0, 1, 4, 1, 4, 0, 4],
        bass=['R...5...O...5.x.', 'R...5...O.x.a...'],
        drums=['k...s...k..gs...', '..h...h...h...h.', 'y...............'], alt=['k.g.s..gk.k.s.g.', 'h.h.h.h.h.h.h.o.', 'y.......y.......'],
        toys=['..w...v...w...v.', '..............q.', '......p.........'],
        a='4 . 4 5 4 . 2 . | 0 - . 2 4 - . . | 3 . 3 4 3 . 1 . | 4 - - . 6 - . . | 3 . 3 4 5 . 8 . | 7 . 6 . 5 . 4 . | 2 4 7 4 9 . 7 . | 8 - 6 - 4 - . .',
        b='7 - 4 - 2 - 4 - | 7 - 9 - 11 - . . | 10 - 8 - 5 - 8 - | 11 - - 10 8 - . . | 10 9 8 7 8 . 5 . | 6 7 8 6 4 - . . | 9 . 9 . 7 . 4 . | 6 - 8 - 11 - - .',
        sections=[(8, 0, 'a'), (8, 0, 'b stab'), (8, 2, 'a stab alt'), (4, 2, 'break'), (8, 4, 'b stab mallet alt'), (4, 0, 'break turn')]),
    'play_fair': dict(
        bpm=128, root=48, scale=MIX, swing=0.3, lead='organ', stab='organ', chords=[0, 3, 0, 4, 0, 3, 4, 0],
        bass=['R..xO.R.5..xO.7.', 'R..xO.R.5.R.O.a.'],
        drums=['k..gs..gk.k.s..g', 'h.h.h.h.h.h.h.o.'], alt=['k.kgs..gkgk.s.kg', 'hhh.hhh.hhh.hho.', '........y.......'],
        toys=['..b.......b.....', 'w..w..w...w.w...', '..............p.'],
        a='0 2 4 . 4 . 2 . | 3 5 7 . 7 . 5 . | 4 . 2 . 0 . 2 4 | 6 - 4 - . . . . | 0 2 4 . 7 . 4 . | 5 . 7 . 10 - . . | 8 . 6 . 4 . 6 . | 7 - - . . . . .',
        b='7,8 9 . 7 4 . 7 . | 8 - 7 - 5 - . . | 9 . 7 . 4 . 2 . | 4 - 6 - 8 - . . | 7,8 9 . 7 11 . 9 . | 10 - 8 - 7 - 5 - | 6 . 6 8 . 8 11 . | 7 - - - . . . .',
        sections=[(8, 0, 'a'), (8, 0, 'b stab'), (8, 3, 'a stab alt'), (4, 3, 'break'), (8, 5, 'b mallet stab alt'), (4, 0, 'break turn')]),
    # ---- Frosty Peaks: glockenspiel, squeeze box, sleigh bells and tunes that leap from peak to peak
    'race_alps': dict(
        bpm=160, root=52, scale=MAJ, swing=0.0, lead='glock', stab='reeds', chords=[0, 4, 5, 3, 0, 4, 3, 4],
        bass=['R...5.R.O...5.R.', 'R...5.R.O.x.5.a.'],
        drums=['k...s...k.k.s...', 'i.i.i.i.i.i.i.i.'], alt=['k..ks..gk.k.s.gg', 'iiiiiiiiiiiiiiii', '..h...h...h...o.'],
        toys=['....w.......w.v.', '..............p.'],
        a='0 . 4 . 4 3 2 4 | 6 . 4 . 4 - . . | 5 . 7 . 9 7 5 . | 7 - 5 - 3 - . . | 0 . 4 . 7 . 9 8 | 7 6 . 8 11 - . . | 10 . 9 7 5 . 7 . | 6 - 8 - 4 - . .',
        b='7 . 11 . 9 . 11 . | 8 - 11 - 6 - . . | 7 . 12 . 9 . 12 . | 10 - 7 - 5 - . . | 7 . 11 . 14 - 11 . | 13 . 11 . 8 - . . | 12 10 7 10 12 . 10 . | 11 - 8 - 6 - 4 -',
        sections=[(8, 0, 'a stab'), (8, 0, 'b stab'), (8, 2, 'a stab alt'), (4, 2, 'break'), (8, 3, 'b stab alt'), (4, 0, 'break turn')]),
    'play_alps': dict(
        bpm=124, root=55, scale=MAJ, swing=0.18, lead='glock', stab='reeds', chords=[0, 5, 3, 4, 2, 5, 1, 4],
        bass=['R..x..R.O...5.x.', 'R..x..R.5...a...'],
        drums=['k.....s.k.k...s.', 'i...i...i...i...', '..j...j...j...j.'], alt=['k..g..s.kgk...sg', 'i.i.i.i.i.i.i.i.', '..h...h...h...o.'],
        toys=['..w....v..w.....', '........y.......', '............p...'],
        a='4 - . 2 4 . 7 . | 5 - . 4 2 . . . | 3 - . 5 7 . 5 . | 6 - 4 - . . . . | 6 - . 4 6 . 8 . | 7 - . 5 9 . . . | 8 7 5 3 5 . 3 . | 4 - 6 - . . . .',
        b='9 . 11 . 9 7 . . | 9 . 7 . 5 - . . | 10 . 12 . 10 7 . . | 8 . 11 . 6 - . . | 9 . 11 . 13 11 . . | 12 . 9 . 7 - . . | 8 10 12 10 8 . 5 . | 6 - 8 - 11 - - .',
        sections=[(8, 0, 'a'), (8, 0, 'b stab'), (8, 2, 'a stab alt'), (4, 2, 'break'), (8, 5, 'b stab alt'), (4, 0, 'break turn')]),
}


class Song:
    def __init__(self, d):
        self.d = d
        self.step = 60 / d['bpm'] / 4
        self.bars = sum(s[0] for s in d['sections'])
        self.n = int(round(self.bars * 16 * self.step * SR))
        self.bus = {k: np.zeros((2, self.n)) for k in ('drums', 'bass', 'lead', 'chord')}
        self.duck = np.zeros(self.n)

    def at(self, pos):
        """Sample index of a step; off-beats lean back when the song swings."""
        whole = int(pos)
        late = self.d['swing'] * self.step if whole % 4 == 2 else (self.d['swing'] * 0.6 * self.step if whole % 2 else 0)
        return int((pos * self.step + late) * SR)

    def put(self, bus, pos, x, vol=1.0, pan=0.0):
        if x.ndim == 1:
            x = np.stack([x * np.cos((pan + 1) * np.pi / 4), x * np.sin((pan + 1) * np.pi / 4)]) * 1.2
        i = self.at(pos) % self.n
        m = x.shape[1]
        if i + m <= self.n:
            self.bus[bus][:, i:i + m] += x * vol
        else:                                             # the tail carries over to the start of the loop
            k = self.n - i
            self.bus[bus][:, i:] += x[:, :k] * vol
            self.bus[bus][:, : m - k] += x[:, k:] * vol

    def deg(self, x, lift):
        o, i = divmod(x, 7)
        return self.d['root'] + lift + self.d['scale'][i] + 12 * o

    def run(self):
        d = self.d
        pos = 0
        parse = {k: [b.split() for b in d[k].split('|')] for k in 'ab'}
        last_tune = parse['a']
        for si, (bars, lift, opts) in enumerate(d['sections']):
            opts = opts.split()
            last_tune = parse['a'] if 'a' in opts else (parse['b'] if 'b' in opts else last_tune)
            for b in range(bars):
                ci = b % len(d['chords'])
                ch = d['chords'][ci]
                nxt = d['chords'][(b + 1) % len(d['chords'])]
                if 'turn' in opts:                        # walk home: IV IV V V of the first key
                    ch, nxt = [3, 3, 4, 4][b % 4], [3, 4, 4, 0][b % 4]
                self.bar(pos, b, bars, ch, nxt, lift, opts, last_tune[b % 8], si)
                pos += 16
        return self.master()

    def bar(self, pos, b, bars, ch, nxt, lift, opts, tune, si):
        d = self.d
        r = np.random.default_rng(pos + 3)
        brk = 'break' in opts
        fill = b == bars - 1
        # ---- drums
        lines = d['alt'] if 'alt' in opts else d['drums']
        for ln in lines:
            for s, c in enumerate(ln):
                if c == '.' or (fill and s >= 8) or (brk and b < 2 and c in 'ksg'):
                    continue
                self.drum(pos + s, c, r)
        if fill:
            for s, c in enumerate(['s.sst.uu', 'ssttuuss', 't.u.sskk', 's.s.ssss'][(si + b) % 4]):
                if c != '.':
                    self.drum(pos + 8 + s, c, r, 0.7 + 0.05 * s)
        if b == 0:
            self.drum(pos, 'x', r)
        for i, ln in enumerate(d['toys']):
            if brk or (b + i) % 2 == 1 or 'mallet' in opts:
                for s, c in enumerate(ln):
                    if c != '.':
                        self.drum(pos + s, c, r)
        # ---- bass
        root = self.deg(ch, lift) - 12
        while root > 47:
            root -= 12
        pat = d['bass'][b % 2]
        for s, c in enumerate(pat):
            if c == '.' or (brk and b < 2 and s % 8):
                continue
            hold = 1
            while s + hold < 16 and pat[s + hold] == '.':
                hold += 1
            dur = round(min(hold, 3) * self.step * 0.92, 4)
            up = self.deg(nxt, lift) - 12
            while up > 47:
                up -= 12
            note = {'R': root, 'O': root + 12, 'x': root, '5': root + 7, '7': root + 10, '3': root + 4, 'a': up - 1}[c]
            self.put('bass', pos + s, slap(note, dur, c == 'O', c == 'x'), 0.5 if c != 'x' else 0.34)
        # ---- chords
        v = [self.deg(ch + k, lift) for k in (2, 4, 6, 8)]
        v = tuple(m - 12 if m > 72 else m for m in v)
        if brk or si == 0:
            self.put('chord', pos, pad(v, round(16 * self.step, 4)), 0.3 if brk else 0.16)
        if 'stab' in opts or brk:
            for s, ln_ in ((2, 1), (6, 1), (9, 1), (12, 2)) if b % 2 == 0 else ((2, 1), (5, 1), (10, 2)):
                how = d.get('stab')
                if how == 'organ':                        # the pah after every oom
                    for q, m in enumerate(v[:3]):
                        self.put('chord', pos + 2 + 4 * ((s + 1) // 4 % 4), organ(m, round(self.step * 1.1, 4)), 0.13, (q - 1) * 0.5)
                elif how == 'reeds':
                    self.put('chord', pos + s, reeds(v, round(ln_ * self.step * 0.95, 4)), 0.5)
                else:
                    self.put('chord', pos + s, stab(v, round(ln_ * self.step * 0.9, 4)), 0.42)
        if 'mallet' in opts:
            order = [0, 1, 2, 3, 2, 1, 3, 2] if b % 2 == 0 else [3, 2, 1, 0, 1, 2, 3, 1]
            for s in range(16):
                if s % 4 != 3 or b % 4 == 3:
                    self.put('chord', pos + s, mallet(v[order[s % 8]] + 12), 0.17, 0.5 if s % 2 else -0.5)
        # ---- tune
        if brk:
            return
        prev = None
        for s, tok in enumerate(tune):
            if tok in '.-':
                if tok == '.':
                    prev = None
                continue
            subs = tok.split(',')
            hold = 1
            while len(subs) == 1 and s + hold < 8 and tune[s + hold] == '-':
                hold += 1
            for k, q in enumerate(subs):
                note = self.deg(int(q), lift) + 12
                dur = round((hold * 2 / len(subs)) * self.step * 0.9, 4)
                p = pos + s * 2 + k
                kind = d['lead']
                if kind == 'bulb':
                    self.put('lead', p, bulb(note, dur, prev), 0.4)
                    if 'alt' in opts:                     # a second voice a third below
                        self.put('lead', p, bulb(self.deg(int(q) - 2, lift) + 12, dur), 0.17, 0.35)
                elif kind == 'honk':
                    self.put('lead', p, honk(note, dur), 0.4)
                    if 'alt' in opts:
                        self.put('lead', p, bulb(note + 12, dur), 0.14, -0.3)
                elif kind == 'organ':
                    self.put('lead', p, organ(note, dur), 0.30, -0.08)
                    if 'alt' in opts:
                        self.put('lead', p, organ(self.deg(int(q) - 2, lift) + 12, dur), 0.14, 0.4)
                elif kind == 'glock':
                    self.put('lead', p, glock(note + 12), 0.40, 0.12)
                    self.put('lead', p, bulb(note, dur, prev), 0.24, -0.12)
                    if 'alt' in opts:
                        self.put('lead', p, glock(self.deg(int(q) - 2, lift) + 24), 0.16, -0.4)
                else:
                    self.put('lead', p, mallet(note), 0.5, -0.1)
                    self.put('lead', p, bulb(note, dur, prev), 0.16, 0.15)
                prev = note

    def drum(self, pos, c, r, vol=1.0):
        v = DRUM_VOL[c] * vol * (r.uniform(0.86, 1.0) if c not in 'ks' else 1.0)
        self.put('drums', pos, DR[c], v, DRUM_PAN.get(c, 0.0))
        if c == 'k':
            i = self.at(pos) % self.n
            m = min(N(0.16), self.n - i)
            self.duck[i:i + m] = np.maximum(self.duck[i:i + m], np.exp(-T(m) / 0.06))

    def master(self):
        b = self.bus
        k = 1 - 0.45 * self.duck
        dry = b['drums'] * 0.95 + b['bass'] * (1 - 0.3 * self.duck) * 0.95 + b['chord'] * k * 1.05 + b['lead'] * 1.0
        send = b['lead'] * 0.5 + b['chord'] * 0.5 + b['drums'] * 0.12
        m = N(0.9)
        ir = np.stack([hp(np.random.default_rng(s).normal(size=m), 350) * np.exp(-T(m) / 0.2) for s in (1, 2)])
        ir /= np.sqrt(np.sum(ir ** 2, axis=1, keepdims=True))
        # circular convolution keeps the loop seamless
        wet = np.fft.irfft(np.fft.rfft(send, axis=1) * np.fft.rfft(ir, self.n, axis=1), self.n, axis=1)
        # wider chords and echo; bass and drums stay in the middle
        side = np.array([1.0, -1.0])[:, None]
        for part, w in ((b['chord'] * k, 0.55), (0.2 * wet, 0.5)):
            dry = dry + side * (part[0] - part[1]) / 2 * w
        x = dry + 0.2 * wet
        # phone speakers cannot play deep bass: less of it, more snap and air on top
        f = np.fft.rfftfreq(self.n, 1 / SR)
        gain = -30 / (1 + (f / 32) ** 4) - 5.5 / (1 + (f / 150) ** 2) + 4.5 / (1 + (2400 / np.maximum(f, 1)) ** 2)
        x = np.fft.irfft(np.fft.rfft(x, axis=1) * 10 ** (gain / 20), self.n, axis=1)
        x /= np.sqrt(np.mean(x ** 2)) / 0.17
        return np.tanh(x * 1.15) * 0.86


def save_ogg(name, x):
    raw = (np.clip(x.T, -1, 1) * 32767).astype('<i2').tobytes()
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', os.path.join(OUT, 'music_%s.ogg' % name)], input=raw, check=True)


def song(name):
    x = Song(SONGS[name]).run()
    save_ogg(name, x)
    print('music', name, '%.1fs' % (x.shape[1] / SR), 'loudness %.1f dB' % (20 * np.log10(np.sqrt(np.mean(x ** 2)))), 'peak %.2f' % np.max(np.abs(x)))


# ================================================================ effects

def write(name, x, peak=0.85):
    x = np.asarray(x, float)
    x = x / (np.max(np.abs(x)) or 1.0) * peak
    f = min(len(x), 220)
    x[-f:] *= np.linspace(1, 0, f)
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())


VOWEL = {'a': (850, 1300, 2700), 'o': (520, 900, 2500), 'u': (380, 800, 2300), 'i': (330, 2300, 3100), 'e': (560, 1900, 2700), 'w': (330, 700, 2200)}


def voice(f0s, vowels, dur, breath=0.05, size=1.45, curve=None):
    """A small rubbery creature: a buzzing source through mouth shapes that blend into each other."""
    n = N(dur)
    t = np.linspace(0, 1, n)
    f = np.interp(t, np.linspace(0, 1, len(f0s)), f0s) * (1 + 0.02 * np.sin(2 * np.pi * 7 * T(n)) + 0.012 * lp(noise(n), 25) * 6)
    src = osc(f, n, 'saw') + 0.35 * osc(f, n, 'square') + breath * noise(n)
    out = np.zeros(n)
    k = len(vowels)
    pos = t * (k - 1) if k > 1 else np.zeros(n)
    for i, v in enumerate(vowels):
        w = np.clip(1 - np.abs(pos - i), 0, 1)
        if not w.any():
            continue
        y = 0.18 * lp(src, 700)
        for j, fm in enumerate(VOWEL[v]):
            fm = min(fm * size, 9000)
            y = y + bp(src, fm * 0.88, fm * 1.12) * (1.6, 1.0, 0.45)[j]
        out += y * w
    e = np.minimum(1, t * dur / 0.018) * np.minimum(1, (1 - t) * dur / 0.07)
    if curve is not None:
        e = e * np.interp(t, np.linspace(0, 1, len(curve)), curve)
    return np.tanh(1.6 * out / (np.max(np.abs(out)) + 1e-9)) * e


def thump(f0, f1, dur, dec):
    n = N(dur)
    return osc(glide(f0, f1, n, 0.5), n) * env(n, 0.001, dec)


def puff(dur, a, b, dec, att=0.001):
    n = N(dur)
    return bp(noise(n), a, b) * env(n, att, dec)


def squeak(f0, f1, dur, vol=1.0):
    n = N(dur)
    f = glide(f0, f1, n, 0.6) * (1 + 0.06 * np.sin(2 * np.pi * 42 * T(n)))
    return bp(osc(f, n, 'square'), 700, 6000) * env(n, 0.01, dur * 0.5, dur * 0.2, 0.03) * vol


def bell(note, dur=0.5, vol=1.0):
    n = N(dur)
    f = midi(note)
    return (osc(f, n) * env(n, 0.001, dur * 0.4) + 0.4 * osc(f * 2.76, n) * env(n, 0.001, dur * 0.12) + 0.25 * osc(f * 2, n) * env(n, 0.001, dur * 0.25)) * vol


def crowd(dur, vowels, lo, hi, shape, people=70, hiss=0.5):
    n = N(dur)
    out = np.zeros(n)
    for _ in range(people):
        d = rng.uniform(0.35, 0.9) * dur
        st = rng.uniform(0, dur - d) ** 1.3 if dur > 1 else 0
        f = rng.uniform(lo, hi)
        v = voice([f * 0.9, f * rng.uniform(1.0, 1.25), f * rng.uniform(0.8, 1.05)], vowels, d, 0.12, rng.uniform(1.0, 1.35))
        i = min(int(st * SR), n - len(v))
        out[max(i, 0):max(i, 0) + len(v)] += v * rng.uniform(0.3, 1.0)
    out = out / np.max(np.abs(out)) + hiss * bp(noise(n), 700, 5200)
    out *= np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(shape)), shape)
    m = N(0.6)
    ir = noise(m) * np.exp(-T(m) / 0.16)
    wet = fftconvolve(out, ir)[:n]
    return lp(out * 0.6 + wet / np.max(np.abs(wet)) * 0.7, 6500)


def sfx():
    r = rng
    for i in range(3):
        k = 1 + 0.1 * (i - 1)
        write('jump_%d' % i, mix((0, thump(230 * k, 620 * k, 0.15, 0.07)), (0, puff(0.08, 500, 2600, 0.03) * 0.4), (0.01, squeak(520 * k, 900 * k, 0.09, 0.18))))
        write('land_%d' % i, mix((0, thump(170 * k, 60, 0.16, 0.05)), (0, puff(0.12, 250, 1700, 0.04) * 0.8), (0.015, squeak(760 * k, 420 * k, 0.07, 0.12))))
        write('hit_%d' % i, mix((0, np.tanh(2.5 * thump(330 * k, 60, 0.26, 0.08))), (0, puff(0.1, 700, 5000, 0.025) * 1.0), (0.03, squeak(1250 * k, 560 * k, 0.16, 0.42)), (0.05, DR['b'] * 0.35)))
        write('bump_%d' % i, mix((0, thump(260 * k, 110, 0.12, 0.045)), (0.005, squeak(700 * k, 1050 * k, 0.1, 0.35))))
        write('crack_%d' % i, mix((0, puff(0.06, 1200, 6000, 0.012)), (0, DR['w'] * 0.6 * k), (0.03, puff(0.05, 900, 4000, 0.014) * 0.6)))
        # voices
        f = 430 * (0.92 + 0.1 * i)
        write('v_jump_%d' % i, voice([f, f * 1.5], [['u', 'a'], ['w', 'i'], ['o', 'e']][i], 0.17, curve=[0.8, 1, 0.5]), 0.7)
        write('v_hit_%d' % i, voice([f * 1.35, f * 0.95, f * 0.7], [['a', 'u'], ['o', 'u'], ['e', 'a', 'u']][i], 0.24 + 0.04 * i, 0.12, curve=[1, 0.9, 0.3]), 0.75)
        write('v_fall_%d' % i, voice([f * 1.3, f * 1.75, f * 1.5, f * 0.8], [['w', 'a', 'a', 'o'], ['u', 'a', 'e', 'a'], ['o', 'a', 'a', 'u']][i], 0.85, 0.08, curve=[0.7, 1, 0.9, 0.35]), 0.75)
        write('v_yay_%d' % i, voice([f, f * 1.7, f * 1.9, f * 1.5], [['w', 'u', 'u'], ['i', 'e', 'a'], ['w', 'i', 'i']][i], 0.5, 0.06, curve=[0.7, 1, 1, 0.5]), 0.75)
    for i in range(4):
        write('step_%d' % i, mix((0, thump(150 + 18 * i, 85, 0.06, 0.018)), (0, puff(0.05, 900 + 150 * i, 3200, 0.012) * 0.5)), 0.6)
    for i in range(2):
        k = 1 + 0.12 * i
        n = N(0.5)
        spring = osc(glide(190 * k, 760 * k, n, 0.45) * (1 + 0.16 * np.sin(2 * np.pi * 17 * T(n)) * np.exp(-T(n) / 0.2)), n, 'tri') * env(n, 0.002, 0.18, 0.05)
        write('bounce_%d' % i, mix((0, spring), (0, thump(140, 60, 0.12, 0.05))))
        write('dive_%d' % i, mix((0, puff(0.32, 400, 2400 * k, 0.12, 0.05)), (0, thump(480 * k, 210, 0.2, 0.09) * 0.5)))
        n = N(0.8)
        plops = [(0.12 + 0.07 * j + r.uniform(0, 0.03), thump(r.uniform(300, 500), r.uniform(700, 1300), 0.08, 0.03) * 0.35) for j in range(6)]
        write('splash_%d' % i, mix((0, thump(210, 55, 0.25, 0.09)), (0, sweep_lp(noise(n), 6000, 700, 4) * env(n, 0.004, 0.2, 0.03)), *plops))
    write('grab', mix((0, squeak(640, 480, 0.09, 0.8)), (0, thump(280, 180, 0.07, 0.03))))
    write('climb', mix((0, squeak(420, 700, 0.13, 0.7)), (0.1, squeak(560, 940, 0.12, 0.7))))
    write('slide', puff(0.35, 700, 3500, 0.14, 0.03), 0.6)
    write('door', mix((0, np.tanh(3 * thump(240, 50, 0.35, 0.1))), (0, puff(0.25, 500, 5500, 0.06)), *[(0.05 + 0.05 * j, DR['w' if j % 2 else 'v'] * 0.5 * r.uniform(0.6, 1)) for j in range(5)]))
    write('thud', mix((0, thump(210, 90, 0.18, 0.05)), (0.01, squeak(500, 340, 0.12, 0.4))))
    write('beep', mix((0, bell(76, 0.3)), (0, DR['k'] * 0.7), (0, DR['c'] * 0.3)))
    write('go', mix((0, stab((67, 71, 74, 79), 0.6, 4200).sum(0)), (0, DR['x'] * 0.6), (0, DR['k']), (0.0, voice([420, 620, 560], ['o', 'o', 'u'], 0.45) * 0.3)))
    write('qualify', mix(*[(i * 0.075, bell(72 + m, 0.7, 0.8) + 0.0) for i, m in enumerate([0, 4, 7, 11, 14, 19])], (0.45, stab((72, 76, 79, 83), 0.7, 4000).sum(0) * 0.9), (0.45, DR['x'] * 0.5)))
    write('ding', bell(88, 0.35))
    write('star', mix((0, bell(84, 0.4)), (0.05, bell(91, 0.45)), (0, DR['p'] * 0.4)))
    # a slide down the stairs, original to this game
    tune = [(0, 65), (0.2, 63), (0.4, 60), (0.62, 54)]
    write('eliminated', mix(*[(t, honk(m, 0.18 if i < 3 else 0.7)) for i, (t, m) in enumerate(tune)], (0.62, DR['b'] * 0.7), (1.0, DR['q'] * 0.35)))
    write('click', mix((0, DR['p'] * 0.7), (0, DR['w'] * 0.25)), 0.7)
    write('tick', DR['w'][: N(0.06)] * env(N(0.06), 0.001, 0.02), 0.6)
    write('pop', DR['p'])
    write('whoosh', puff(0.5, 350, 2600, 0.14, 0.14))
    write('swish', puff(0.24, 900, 5200, 0.06, 0.06), 0.5)
    write('stamp', mix((0, np.tanh(3 * thump(190, 45, 0.4, 0.12))), (0, DR['c'] * 0.8), (0, DR['x'][: N(0.7)] * 0.4)))
    write('unlock', mix(*[(i * 0.08, bell(76 + m, 0.7, 0.8)) for i, m in enumerate([0, 5, 9, 12, 17])], (0.4, DR['x'] * 0.3)))
    n = N(0.7)
    write('whistle', bp(osc(2250 + 160 * np.sign(np.sin(2 * np.pi * 31 * T(n))), n, 'sine') + 0.15 * noise(n), 1500, 5000) * np.interp(np.linspace(0, 1, n), [0, 0.03, 0.22, 0.27, 0.32, 0.9, 1], [0, 1, 1, 0, 1, 1, 0]))
    write('cheer_0', crowd(2.2, ['w', 'u', 'a'], 190, 460, [0, 1, 0.9, 0.55, 0.0]))
    write('cheer_1', crowd(1.9, ['i', 'e', 'a'], 210, 520, [0, 0.9, 1, 0.5, 0.0]))
    write('aww', crowd(1.7, ['o', 'a', 'o'], 170, 330, [0, 0.8, 1, 0.5, 0.0], 50, 0.15))
    write('ooh', crowd(1.1, ['u', 'o', 'u'], 200, 380, [0, 0.9, 0.8, 0.0], 40, 0.12))
    # murmuring crowd with a little sea, loops without a seam
    n = N(9.0)
    x = np.zeros(n)
    for _ in range(170):
        f = r.uniform(150, 380)
        v = voice([f, f * r.uniform(0.85, 1.3), f], r.choice(list('aeou'), 3).tolist(), r.uniform(0.25, 0.8), 0.1, 1.15) * r.uniform(0.2, 1)
        i = r.integers(0, n)
        x[(i + np.arange(len(v))) % n] += v
    spec = np.fft.rfft(noise(n)) * np.exp(-np.abs(np.fft.rfftfreq(n, 1 / SR) - 500) / 900)
    x = np.fft.irfft(np.fft.rfft(x) * np.exp(-np.fft.rfftfreq(n, 1 / SR) / 2600), n)
    sea = np.fft.irfft(spec, n) * (1 + 0.45 * np.sin(2 * np.pi * 2 * np.arange(n) / n))
    y = x / np.max(np.abs(x)) * 0.5 + sea / np.max(np.abs(sea)) * 0.4
    save_ogg('crowd', np.stack([y, np.roll(y, N(1.7))]) / np.max(np.abs(y)) * 0.6)
    print('effects done')


def toys():
    """Sounds of the newer rounds: wind-up ducks, the lighthouse horn and the clock tower."""
    for i in range(3):
        k = [1.0, 1.16, 0.88][i]
        n = N(0.17)
        f = np.interp(np.linspace(0, 1, n), [0, 0.2, 1], [430 * k, 520 * k, 300 * k])
        reed = np.tanh(3 * osc(f, n, 'saw'))
        q = (bp(reed, 850 * k, 1500 * k) * 1.4 + bp(reed, 2300, 3100) * 0.5) * env(n, 0.006, 0.09, 0.03)
        write('quack_%d' % i, mix((0, q), (0.0, squeak(1300 * k, 900 * k, 0.05, 0.15)), (0.12, DR['w'] * 0.15)), 0.7)
    n = N(1.5)
    low = sum(osc(f, n, 'saw') * a for f, a in ((midi(38), 1.0), (midi(38) * 1.006, 0.8), (midi(45), 0.5)))
    write('horn', lp(np.tanh(low), 620) * np.interp(np.linspace(0, 1, n), [0, 0.08, 0.7, 1], [0, 1, 0.85, 0]), 0.7)
    n = N(1.8)
    t = T(n)
    ring = sum(a * np.sin(2 * np.pi * midi(57) * r * t) * np.exp(-t / d) for r, a, d in ((0.5, 0.5, 1.1), (1, 1.0, 0.8), (1.19, 0.55, 0.6), (1.5, 0.4, 0.45), (2.0, 0.5, 0.35), (2.74, 0.25, 0.18), (3.76, 0.15, 0.1)))
    write('toll', mix((0, ring * env(n, 0.002, 1.2)), (0, DR['w'] * 0.4)), 0.75)
    print('toys done')


def party():
    """Sounds of the glide, boss, rhythm, bumper, tag and water balloon rounds."""
    write('flap', mix((0, puff(0.16, 300, 1800, 0.05, 0.01)), (0.02, thump(260, 120, 0.12, 0.04) * 0.8), (0.05, puff(0.2, 700, 3000, 0.07, 0.03) * 0.5)), 0.7)
    for i in range(2):
        k = 1 + 0.18 * i
        write('bonk_%d' % i, mix((0, thump(520 * k, 250 * k, 0.16, 0.05)), (0, DR['w'] * 0.6), (0.02, squeak(900 * k, 1300 * k, 0.1, 0.3))))
        write('splat_%d' % i, mix((0, DR['p'] * 0.8), (0, sweep_lp(noise(N(0.45)), 7000, 900, 5) * env(N(0.45), 0.002, 0.1, 0.02)), *[(0.06 + 0.05 * j, thump(420 + 130 * j * k, 900 + 100 * j, 0.06, 0.02) * 0.3) for j in range(4)]))
    # a grumpy crab, half growl and half bubbles
    n = N(1.0)
    wob = 1 + 0.22 * np.sin(2 * np.pi * 23 * T(n)) + 0.1 * np.sin(2 * np.pi * 7 * T(n))
    f = np.interp(np.linspace(0, 1, n), [0, 0.25, 1], [92, 128, 70]) * wob
    write('growl', mix((0, lp(np.tanh(3.0 * osc(f, n, 'saw')), 900) * env(n, 0.05, 0.4, 0.3)), *[(0.15 + 0.09 * j, thump(200 + 40 * j, 420 + 60 * j, 0.09, 0.03) * 0.35) for j in range(7)]), 0.85)
    # two drums that nobody can mix up: a deep one and a bright one
    write('drum_low', mix((0, np.tanh(2.2 * thump(190, 72, 0.5, 0.16))), (0, DR['c'] * 0.35), (0, puff(0.06, 500, 3500, 0.015) * 0.5)), 0.9)
    write('drum_high', mix((0, thump(560, 420, 0.28, 0.09)), (0, bell(81, 0.3, 0.5)), (0, DR['w'] * 0.7)), 0.8)
    write('drum_hat', puff(0.07, 6000, 12000, 0.018), 0.35)
    write('miss', mix((0, honk(50, 0.22)), (0.02, squeak(500, 220, 0.2, 0.5))), 0.75)
    write('clam', mix((0, DR['w'] * 0.7), (0.0, DR['v'] * 0.6), (0.01, thump(900, 700, 0.05, 0.015) * 0.5)), 0.7)
    write('snap', mix((0, np.tanh(3 * thump(300, 48, 0.5, 0.13))), (0, DR['c']), (0, puff(0.3, 700, 6500, 0.05)), (0.03, DR['x'][: N(0.8)] * 0.35)), 0.95)
    write('throw', mix((0, puff(0.22, 700, 3400, 0.06, 0.03)), (0, squeak(380, 760, 0.12, 0.35))), 0.7)
    write('chime', mix((0, bell(79, 0.5)), (0.03, bell(86, 0.5, 0.7)), (0.0, DR['p'] * 0.5)), 0.75)
    print('party done')


def fair():
    """Sounds of the cannon, slide, tide, sunbeam, parcel, pump, whale and conch rounds."""
    for i in range(2):
        k = 1 + 0.12 * i
        write('boom_%d' % i, mix((0, np.tanh(3 * thump(210 * k, 46, 0.6, 0.15))), (0, puff(0.5, 300, 5200, 0.09)), (0.03, squeak(300 * k, 900 * k, 0.3, 0.35))), 0.95)
    for i in range(3):
        k = 1 + 0.12 * i
        write('pump_%d' % i, mix((0, puff(0.26, 500 * k, 3600, 0.07, 0.02)), (0, squeak(240 * k, 520 * k, 0.16, 0.6)), (0, thump(170, 90, 0.14, 0.05) * 0.7)), 0.8)
    # a big animal under water: a slow slide with a wobble, and its own echo
    for i, (a, b, c) in enumerate(((98, 190, 120), (150, 92, 210))):
        n = N(1.7)
        f = np.interp(np.linspace(0, 1, n), [0, 0.45, 1], [a, b, c]) * (1 + 0.012 * np.sin(2 * np.pi * 5.2 * T(n)))
        one = (osc(f, n) + 0.35 * osc(2 * f, n) + 0.12 * osc(3 * f, n)) * env(n, 0.18, 0.9, 0.5, 0.4)
        write('whale_%d' % i, mix((0, one), (0.28, one * 0.35), (0.56, one * 0.15)), 0.85)
    write('freeze', mix(*[(0.035 * j, bell(91 + (j * 5) % 13, 0.4, 0.5)) for j in range(7)], (0, puff(0.5, 4000, 11000, 0.16, 0.05) * 0.4)), 0.7)
    write('doorbell', mix((0, bell(76, 0.6)), (0.17, bell(72, 0.7))), 0.8)
    n = N(1.1)
    f = np.interp(np.linspace(0, 1, n), [0, 0.12, 1], [150, 220, 218])
    write('conch', mix((0, lp(np.tanh(2 * osc(f, n, 'saw')), 1500) * env(n, 0.06, 0.6, 0.35, 0.2)), (0, puff(0.5, 300, 1800, 0.2, 0.05) * 0.5)), 0.85)
    n = N(2.2)
    write('wave', sweep_lp(noise(n), 700, 3800, 1.0) * np.interp(np.linspace(0, 1, n), [0, 0.45, 1], [0, 1, 0]) ** 1.5, 0.7)
    print('fair done')


def worlds():
    """Steps on wood and snow, and falling into a cloud."""
    r = np.random.default_rng(31)
    for i in range(4):
        k = 1 + 0.09 * (i - 1.5)
        write('step_wood_%d' % i, mix((0, thump(290 * k, 170 * k, 0.09, 0.022)), (0, osc(610 * k, N(0.06)) * env(N(0.06), 0.001, 0.012) * 0.4), (0, puff(0.03, 1200, 5000, 0.006) * 0.35)), 0.6)
        # snow: many tiny crystals give way one after the other
        n = N(0.17)
        x = np.zeros(n)
        for q in np.sort(r.uniform(0, 0.12, 26)):
            m = N(0.012)
            at = int(q * SR)
            x[at:at + m] += bp(r.uniform(-1, 1, m), 1500 * k, 7000) * env(m, 0.0006, 0.003) * r.uniform(0.3, 1.0)
        write('step_snow_%d' % i, mix((0, x * np.interp(np.arange(n), [0, n * 0.35, n], [0.6, 1, 0.1])), (0, puff(0.15, 350, 1300, 0.05, 0.012) * 0.5)), 0.55)
    for i in range(2):
        k = 1 + 0.15 * i
        n = N(0.85)
        whoof = sweep_lp(noise(n), 1500 * k, 260, 3) * env(n, 0.03, 0.22, 0.05, 0.2)
        write('cloud_%d' % i, mix((0, whoof), (0, thump(150 * k, 60, 0.3, 0.1) * 0.7), *[(0.12 + 0.07 * j, bell(88 + [0, 4, 7, 12][j] + i * 2, 0.35, 0.10)) for j in range(4)]), 0.75)
    print('worlds done')


def rounds():
    """Sounds of the carousel, pinata, marmot and kettle rounds."""
    r = np.random.default_rng(77)
    # the organ runs out of air: every pipe slides down and flutters
    n = N(0.62)
    x = sum(osc(glide(midi(m), midi(m) * 0.32, n, 1.6) * (1 + 0.02 * np.sin(2 * np.pi * np.interp(np.arange(n), [0, n], [9, 3]) * T(n))), n, 'saw') for m in (60, 64, 67, 72))
    write('scratch', mix((0, lp(x, 2600) * np.interp(np.arange(n), [0, n * 0.7, n], [1, 0.8, 0])), (0.5, thump(150, 60, 0.25, 0.08) * 2.2)), 0.85)
    for i in range(2):
        k = 1 + 0.12 * i
        # wooden saddle and a small rising toot
        write('hop_on_%d' % i, mix((0, thump(420 * k, 240 * k, 0.1, 0.03)), (0.05, thump(520 * k, 300 * k, 0.1, 0.03) * 0.8), (0.02, squeak(380 * k, 760 * k, 0.17, 0.5))), 0.75)
    for i in range(3):
        k = 1 + 0.1 * (i - 1)
        # a stick on a paper box full of sweets
        rattle = [(0.03 + r.uniform(0, 0.12), osc(r.uniform(1500, 3200) * k, N(0.03)) * env(N(0.03), 0.0005, 0.006) * r.uniform(0.15, 0.4)) for _ in range(9)]
        write('paper_%d' % i, mix((0, thump(230 * k, 110 * k, 0.16, 0.045)), (0, puff(0.12, 700 * k, 5200, 0.028) * 1.0), *rattle), 0.85)
    for i in range(2):
        k = 1 + 0.1 * i
        shower = [(0.05 + r.uniform(0, 0.55) ** 1.4, bell(int(r.choice([84, 86, 88, 91, 93, 96])), 0.22, r.uniform(0.12, 0.3))) for _ in range(20)]
        write('burst_%d' % i, mix((0, puff(0.3, 500 * k, 9000, 0.06) * 1.3), (0, thump(260 * k, 70, 0.3, 0.09)), (0.0, squeak(500 * k, 1400 * k, 0.12, 0.4)), *shower), 0.9)
        write('sweet_%d' % i, mix((0, bell(83 + 2 * i, 0.22, 0.8)), (0.045, bell(88 + 2 * i, 0.26, 0.8)), (0, puff(0.05, 3000, 9000, 0.01) * 0.3)), 0.6)
        # claws in snow and earth
        n = N(0.5)
        x = np.zeros(n)
        for j in range(7):
            m = N(0.075)
            at = int((0.02 + j * 0.065) * SR)
            m = min(m, n - at)
            x[at:at + m] += (bp(r.uniform(-1, 1, m), 350 * k, 2600) * env(m, 0.004, 0.02) * (0.7 + 0.3 * (j % 2)))
        write('dig_%d' % i, x, 0.6)
        # the warning call of a marmot: short, high and a little rough
        n = N(0.24)
        f = np.interp(np.linspace(0, 1, n), [0, 0.12, 0.7, 1], [1900 * k, 2750 * k, 2600 * k, 2050 * k])
        write('whistle_m_%d' % i, (osc(f, n) + 0.25 * osc(f * 2, n) + 0.12 * bp(noise(n), 2200, 5200)) * env(n, 0.008, 0.2, 0.1, 0.05), 0.55)
        n = N(0.75)
        write('sizzle_%d' % i, mix((0, hp(noise(n), 3200 * k) * env(n, 0.006, 0.16, 0.05, 0.3)), (0, bell(79 + 5 * i, 0.3, 0.35)), (0.02, squeak(900 * k, 420 * k, 0.12, 0.25))), 0.6)
    # the kettle: a whistle that climbs and shakes
    n = N(1.5)
    f = np.interp(np.linspace(0, 1, n), [0, 0.5, 1], [820, 1900, 2350]) * (1 + 0.018 * np.sin(2 * np.pi * 11 * T(n)))
    write('kettle', mix((0, (osc(f, n) + 0.5 * osc(f * 1.26, n) + 0.2 * hp(noise(n), 4000)) * np.interp(np.linspace(0, 1, n), [0, 0.2, 0.92, 1], [0.1, 0.6, 1, 0]))), 0.62)
    n = N(2.0)
    gurgle = sum(np.concatenate([np.zeros(int(a * SR)), squeak(170 + 160 * r.random(), 420 + 260 * r.random(), 0.09, 0.45), np.zeros(n)])[:n] for a in np.linspace(0.02, 1.7, 21))
    write('pour', (bp(noise(n), 300, 1700) * 1.1 + gurgle) * np.interp(np.linspace(0, 1, n), [0, 0.06, 0.85, 1], [0, 1, 1, 0]), 0.75)
    n = N(1.3)
    write('steam', mix((0, sweep_lp(hp(noise(n), 900), 9000, 1800, 2) * env(n, 0.01, 0.42, 0.2, 0.4)), (0, thump(140, 48, 0.5, 0.16))), 0.85)
    print('rounds done')


def crew():
    """Partners: a high five (two hands, a sparkle) and being helped up."""
    r = np.random.default_rng(31)
    for i, k in enumerate((1.0, 1.09)):
        n = N(0.16)
        smack = lambda f: bp(r.uniform(-1, 1, n), f * k, f * 3.4 * k) * env(n, 0.0008, 0.028)
        write('clap_%d' % i, mix((0, smack(900) * 1.2), (0.006, smack(1250)), (0, thump(260 * k, 150, 0.09, 0.03) * 0.5), (0.03, bell(84 + 2 * i, 0.4, 0.28)), (0.09, bell(91 + 2 * i, 0.5, 0.3))), 0.8)
    write('help', mix((0, squeak(300, 760, 0.16, 0.8)), (0.10, bell(76, 0.35, 0.35)), (0.18, bell(83, 0.5, 0.4))), 0.6)
    print('crew done')


def victory():
    """Winner's fanfare: a scramble up the stairs, two cheeky key lifts and a big landing."""
    st = 60 / 150 / 4
    parts = []

    def chord(s, notes, ln, v=0.8):
        parts.append((s * st, stab(tuple(notes), round(ln * st, 4), 4200).sum(0) * v))
    for bar, lift in enumerate((0, 3, 5)):
        o = bar * 16
        for s, m in ((0, 67), (2, 71), (3, 74), (6, 72), (8, 74), (10, 76), (12, 79)):
            parts.append(((o + s) * st, honk(m + lift, round((3 if s == 12 else 1.6) * st, 4)) * 0.75))
        chord(o, [55 + lift, 59 + lift, 62 + lift], 3)
        chord(o + 6, [57 + lift, 60 + lift, 64 + lift], 2)
        chord(o + 8, [59 + lift, 62 + lift, 67 + lift], 5)
        for s, c in enumerate('k..ks..kk.k.s.ss'):
            if c != '.':
                parts.append(((o + s) * st, DR[c] * 0.7))
        for s in (0, 3, 6, 8, 11, 14):
            parts.append(((o + s) * st, slap(43 + lift + (12 if s in (6, 14) else 0), round(2 * st, 4), s in (6, 14)) * 0.6))
    e = 48
    chord(e, [60, 64, 67, 71, 74], 14, 1.3)
    parts += [((e + i) * st, bell(84 + m, 0.9, 0.5)) for i, m in enumerate([0, 4, 7, 11, 14, 16, 19, 23])]
    parts += [(e * st, DR['x']), (e * st, DR['k']), (e * st, slap(36, 0.6))]
    write('victory', mix(*parts))
    print('victory done')


def league():
    """A step up in the league: five bells run upstairs, brass answers. A star of the league: one bright knock. A rival left behind."""
    st = 60 / 150 / 4
    parts = [(i * st, bell(m, 0.8, 0.7)) for i, m in enumerate([67, 71, 74, 79, 83])]
    for s, ch, ln in ((6, (62, 67, 71), 2), (8, (64, 69, 72), 2), (10, (67, 71, 74, 79), 9)):
        parts.append((s * st, stab(ch, round(ln * st, 4), 4400).sum(0) * (1.0 if s < 10 else 1.35)))
        parts.append((s * st, DR['k'] * 0.7))
    parts += [((10 + i) * st, bell(86 + m, 0.9, 0.4)) for i, m in enumerate([0, 5, 9, 12, 17])]
    parts += [(10 * st, DR['x'] * 0.8), (10 * st, slap(43, 0.5) * 0.8)]
    write('rankup', mix(*parts), 0.85)
    write('league_star', mix((0, bell(81, 0.6)), (0.02, bell(88, 0.6, 0.6)), (0, DR['w'] * 0.5), (0, thump(420, 260, 0.1, 0.03) * 0.5)), 0.7)
    write('rankdown', mix((0, bell(74, 0.5, 0.8)), (0.16, bell(70, 0.5, 0.8)), (0.32, bell(65, 0.8, 0.8)), (0.32, honk(41, 0.4) * 0.4)), 0.6)
    print('league done')


JOBS = {**{k: functools.partial(song, k) for k in SONGS}, 'sfx': sfx, 'toys': toys, 'party': party, 'fair': fair, 'worlds': worlds, 'rounds': rounds, 'crew': crew, 'victory': victory, 'league': league}


def _job(k):
    JOBS[k]()


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    todo = sys.argv[1:] or list(JOBS)
    with mp.Pool(3) as p:
        p.map(_job, todo, 1)
