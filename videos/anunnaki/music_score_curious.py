"""Original music bed for « Les Anunnaki », synthesised in code (no samples, no rights).

    python music_score.py out/music.wav [seconds] [--from S]

The user's brief (second version, not used: the user chose the first, music_score.py): a modern
educational-documentary bed, curious, playful and slightly mysterious; 104 BPM; plucked strings
and marimba carrying a recognisable motif, a warm bouncy bass, bright piano, soft strings, synth
pads, light percussion (soft kick, shaker, rim), mysterious accents (a glass bell, a rising swell).
No vocals, no chant, no « oriental » scale, nothing dark or epic. The voice band (350-2500 Hz) is
scooped and the motif sits above it.

Two colours, the motif shared by both, changing on the bar after a two-bar swell:
  L  curious  D major 9 colours (Dmaj9 - Bm9 - Gmaj9 - A6sus), the motif on marimba and pizzicato,
              the bouncy bass, kick-shaker-rim, a piano answer
  M  mystery  the same motif in D minor (Dm9 - Bbmaj7#11 - Gm6/9 - A7sus4), sparser: long bass notes,
              a half-time pulse, a darker pad, glass bells
Map (narration time; music.py starts the bed after the intro):
  act 1 L (Sumer, the tablets, the dig) - acts 2-3 M (the Anunnaki, the Atrahasis myth, the flood)
  - act 4 L (the me, kingship, the cities) - act 5 M (the seven gods) until « Le culte… partagé »,
  then L (the shared cult, astronomy, no visitors) and the voiced outro; it ends on a held Dmaj9
  that meets the channel sting (D major add9) on the end screen.
Within each stretch the layers come in every 8 bars and the motif's answer changes each phrase,
so the bed never sounds like a loop.
"""
import sys
import numpy as np
from scipy.signal import fftconvolve, lfilter, butter, sosfilt

SR = 44100
BPM = 104
BEAT = 60 / BPM
BAR = 4 * BEAT
ACTS = [59.533, 38.133, 70.167, 40.633, 65.700]          # acts 1-5 as rendered (out/actN.mp4)
START = np.concatenate([[0], np.cumsum(ACTS)])
END = START[5] + 31.7                                     # the voiced outro up to the end screen
MAP = [(0.0, 'L'), (START[1], 'M'), (START[3], 'L'), (START[4], 'M'), (START[4] + 41.2, 'L')]
rng = np.random.default_rng(104)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def env(n, a, r):
    e = np.ones(n)
    na, nr = min(n, int(a * SR)), min(n, int(r * SR))
    if na:
        e[:na] = np.linspace(0, 1, na) ** 2
    if nr:
        e[-nr:] *= np.linspace(1, 0, nr) ** 1.5
    return e


def lp(x, fc):
    k = np.exp(-2 * np.pi * fc / SR)
    return lfilter([1 - k], [1, -k], x)


def hp(x, fc):
    return x - lp(x, fc)


# ------------------------------------------------------------------ instruments
def marimba(note, vel):
    n = int(1.4 * SR)
    t = np.arange(n) / SR
    f = midi(note)
    out = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.45)
    out += 0.35 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t / 0.08)
    out += 0.08 * np.sin(2 * np.pi * f * 9.9 * t) * np.exp(-t / 0.02)
    click = lp(rng.normal(0, 1, n) * np.exp(-t / 0.002), 3000) * 0.15
    return (out + click) * env(n, 0.001, 0.2) * vel


def pizz(note, vel):
    """Pizzicato strings: a short round pluck."""
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    f = midi(note)
    out = np.zeros(n)
    for k in range(1, 7):
        out += np.sin(2 * np.pi * f * k * t + rng.uniform(0, 6.28)) / k ** 1.4 * np.exp(-t * (5 + 3 * k))
    return lp(out, 3500) * env(n, 0.002, 0.15) * vel


def piano(note, vel, dur=2.0):
    n = int((dur + 1.0) * SR)
    t = np.arange(n) / SR
    f = midi(note)
    out = np.zeros(n)
    for k in range(1, 10):
        fk = f * k * np.sqrt(1 + 0.0004 * k * k)
        if fk > 9000:
            break
        out += np.sin(2 * np.pi * fk * t) / k ** 1.1 * np.exp(-t * (0.9 + 0.7 * k))
    ham = lp(rng.normal(0, 1, n) * np.exp(-t / 0.004), 2500) * 0.08
    return (out + ham) * env(n, 0.002, 0.6) * vel


def bell(note, vel):
    """A glass bell for the mysterious accents: inharmonic partials, a long ring."""
    n = int(4.0 * SR)
    t = np.arange(n) / SR
    f = midi(note)
    out = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t / d)
              for r, a, d in ((1, 1, 2.2), (2.76, 0.4, 1.1), (5.4, 0.18, 0.5), (8.93, 0.08, 0.25)))
    return out * env(n, 0.003, 0.8) * vel


def bass(note, dur, vel):
    """Warm round bass: sine plus a little saw, a plucky envelope, filtered."""
    n = int((dur + 0.2) * SR)
    t = np.arange(n) / SR
    f = midi(note)
    ph = 2 * np.pi * f * t
    saw = sum(np.sin(k * ph) / k for k in range(1, 6))
    out = np.sin(ph) * 0.8 + 0.25 * lp(saw, 500)
    e = np.exp(-t / max(0.12, dur * 0.7)) * 0.7 + 0.3
    return out * e * env(n, 0.004, 0.08) * vel


def pad(notes, dur, vel, bright=1400):
    """Soft strings / synth pad: detuned saws, slow attack, a gently breathing level."""
    n = int((dur + 2.0) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for note in notes:
        for det in (-0.08, 0.0, 0.09):
            f = midi(note) * 2 ** (det / 12)
            ph = 2 * np.pi * f * t + rng.uniform(0, 6.28)
            out += sum(np.sin(k * ph) / k for k in range(1, 6))
    out = lp(lp(out, bright), bright * 1.4) / (len(notes) * 3)
    return out * (0.85 + 0.15 * np.sin(2 * np.pi * t / 5.3)) * env(n, 1.6, 1.8) * vel


def swell(notes, dur, vel):
    """A rising swell (like a reversed cymbal) made of a bright pad, into the next stretch."""
    s = pad(notes, dur, 1.0, 2200)[:int(dur * SR)]
    return s * np.linspace(0, 1, len(s)) ** 3 * vel


def kick(vel):
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    f = 48 + 60 * np.exp(-t / 0.03)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.16) * vel


def shaker(vel):
    n = int(0.12 * SR)
    t = np.arange(n) / SR
    x = hp(rng.normal(0, 1, n), 5000) * np.exp(-t / 0.03)
    return x * np.clip(t / 0.01, 0, 1) * vel


def rim(vel):
    n = int(0.15 * SR)
    t = np.arange(n) / SR
    x = lp(hp(rng.normal(0, 1, n), 1500), 6000) * np.exp(-t / 0.012)
    return (x + np.sin(2 * np.pi * 1700 * t) * np.exp(-t / 0.02) * 0.4) * vel


# ------------------------------------------------------------------ harmony and the motif
CH = {'L': [[50, 54, 57, 61, 64], [47, 54, 57, 61, 62], [43, 50, 54, 57, 62], [45, 52, 54, 57, 62]],
      'M': [[50, 53, 57, 60, 64], [46, 53, 57, 62, 64], [43, 50, 53, 57, 64], [45, 52, 55, 57, 62]]}
ROOT = {'L': [38, 35, 31, 33], 'M': [38, 34, 31, 33]}
# the motif: an eighth-note arpeggio whose top line moves; the answer varies from phrase to phrase
MOTIF = {'L': [[74, 69, 76, 69, 78, 69, 76, 69], [74, 66, 73, 66, 74, 66, 76, 66],
               [74, 67, 71, 67, 74, 67, 78, 67], [73, 69, 76, 69, 74, 69, 71, 69]],
         'M': [[74, 69, 76, 69, 77, 69, 76, 69], [74, 70, 72, 70, 74, 70, 76, 70],
               [74, 67, 70, 67, 74, 67, 76, 67], [73, 69, 76, 69, 74, 69, 72, 69]]}
ANSWERS = {'L': [[81, 78, 76, 74], [78, 76, 73, 71], [81, 83, 81, 78], [76, 78, 81, 85]],
           'M': [[81, 77, 76, 74], [77, 76, 72, 70], [81, 82, 81, 77], [76, 77, 81, 82]]}


def mode_at(t):
    m = 'L'
    for a, k in MAP:
        if t >= a - 1e-6:
            m = k
    return m


def render(total, t_from=0.0):
    n = int((total + 12) * SR)
    L, R = np.zeros(n), np.zeros(n)
    DRY = [np.zeros(n), np.zeros(n)]                          # percussion and bass: little reverb

    def add(sig, at, pan=0.0, g=1.0, dry=False):
        s = int(at * SR)
        e = min(n, s + len(sig))
        if e <= s or s < 0 or g <= 1e-4:
            return
        a_, b_ = (DRY[0], DRY[1]) if dry else (L, R)
        a_[s:e] += sig[:e - s] * g * np.sqrt(0.5 - pan / 2)
        b_[s:e] += sig[:e - s] * g * np.sqrt(0.5 + pan / 2)

    nb = int(min(total, END) / BAR)
    for b in range(nb):
        t = b * BAR
        m = mode_at(t + 0.01)
        s0 = max(a for a, kk in MAP if a <= t + 0.01)
        b0 = int(np.ceil(s0 / BAR - 0.005))                   # the stretch's first bar: chords count from it
        k = ((b - b0) // 2) % 4                               # one chord every two bars
        first = (b - b0) % 2 == 0
        lvl = min(3, (b - b0) // 8)                           # a layer enters every 8 bars of a stretch
        phrase = ((b - b0) // 8) % 4
        nxt = mode_at(t + 2 * BAR + 0.01)
        if nxt != m and mode_at(t + BAR + 0.01) == m:         # a two-bar swell into the next stretch
            add(swell(CH[nxt][0], 2 * BAR, 0.10), t, 0)
        chord, root = CH[m][k], ROOT[m][k]
        if first:
            add(pad(chord, 2 * BAR + 0.5, 0.13 if m == 'L' else 0.17, 1600 if m == 'L' else 1000), t, 0)
        if m == 'L':
            fig = MOTIF['L'][k] if first else MOTIF['L'][k][:6] + ANSWERS['L'][(k + phrase) % 4][2:4]
            for j, nt in enumerate(fig):
                add(marimba(nt, 0.10 if j % 2 == 0 else 0.07), t + j * BEAT / 2, 0.25 if j % 2 else -0.15)
                if lvl >= 1 and j % 2 == 0:
                    add(pizz(nt - 12, 0.07), t + j * BEAT / 2, -0.35)
            for at, nt, d in ((0, root, 0.4), (1.5, root + 12, 0.25), (2, root + 7, 0.4), (3.5, root + 12, 0.2)):
                add(bass(nt, d * BEAT * 2, 0.20), t + at * BEAT, 0, dry=True)
            add(kick(0.18), t, 0, dry=True)
            add(kick(0.12), t + 2 * BEAT, 0, dry=True)
            for j in range(8):
                add(shaker(0.05 if j % 2 else 0.03), t + j * BEAT / 2, 0.4, dry=True)
            if lvl >= 1:
                add(rim(0.05), t + BEAT, -0.3, dry=True)
                add(rim(0.05), t + 3 * BEAT, -0.3, dry=True)
            if lvl >= 2 and b % 4 == 3:                       # the bright piano answers the motif
                for j, nt in enumerate(ANSWERS['L'][(k + phrase) % 4]):
                    add(piano(nt, 0.07, 1.2), t + j * BEAT, 0.15)
            if lvl >= 3 and first:                            # high strings
                add(pad([chord[2] + 12, chord[4] + 12], 2 * BAR, 0.05, 2600), t, 0.2)
        else:
            fig = MOTIF['M'][k]
            for j in range(0, 8, 2):
                add(marimba(fig[j], 0.08), t + j * BEAT / 2, 0.2 if j % 4 else -0.2)
            if first:
                add(bass(root, 2 * BAR - 0.1, 0.20), t, 0, dry=True)
                add(kick(0.14), t, 0, dry=True)
            add(rim(0.035), t + 2 * BEAT, -0.3, dry=True)
            for j in range(4):
                add(shaker(0.025), t + j * BEAT + BEAT / 2, 0.4, dry=True)
            if first and (b // 2) % 2 == 1:                   # a glass bell, high and far
                add(bell(ANSWERS['M'][(k + phrase) % 4][0] + 12, 0.035), t + BEAT * rng.choice([1.5, 2.5]),
                    rng.uniform(-0.6, 0.6))
            if lvl >= 1 and b % 4 == 3:
                for j, nt in enumerate(ANSWERS['M'][(k + phrase) % 4]):
                    add(piano(nt, 0.05, 1.8), t + j * BEAT, -0.15)
    t = nb * BAR
    if total >= END - 1:                                      # a held Dmaj9 into the channel sting
        add(pad(CH['L'][0], 6.0, 0.13, 1600), t, 0)
        add(bass(38, 4.0, 0.17), t, 0, dry=True)
        for j, nt in enumerate([74, 69, 76, 78]):
            add(marimba(nt, 0.08), t + j * BEAT / 2, 0.2)

    m_ = int(2.2 * SR)                                        # a short bright room
    tt = np.arange(m_) / SR
    irs = []
    for d in (0.009, 0.014):
        ir = lp(rng.normal(0, 1, m_) * np.exp(-tt / 0.55), 6000)
        ir[:int(d * SR)] = 0
        irs.append(ir / np.sqrt((ir ** 2).sum()))
    L = 0.75 * L + 0.4 * fftconvolve(L, irs[0])[:n] + DRY[0] + 0.08 * fftconvolve(DRY[0], irs[0])[:n]
    R = 0.75 * R + 0.4 * fftconvolve(R, irs[1])[:n] + DRY[1] + 0.08 * fftconvolve(DRY[1], irs[1])[:n]
    sos = butter(2, [350, 2500], 'bandpass', fs=SR, output='sos')   # room for the narrator
    L, R = L - 0.5 * sosfilt(sos, L), R - 0.5 * sosfilt(sos, R)
    L, R = lp(L, 11000), lp(R, 11000)
    out = np.stack([L, R], 1)[int(t_from * SR):]
    fin = int(2 * SR)
    out[:fin] *= np.linspace(0, 1, fin)[:, None]
    fade = int(5 * SR)
    out[-fade:] *= np.linspace(1, 0, fade)[:, None]
    out /= np.abs(out).max() / 0.7
    return out


def write(path, a):
    import wave
    with wave.open(path, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((a * 32767).astype('<i2').tobytes())


if __name__ == '__main__':
    path = sys.argv[1]
    total = float(sys.argv[2]) if len(sys.argv) > 2 and not sys.argv[2].startswith('--') else END + 7
    t_from = float(sys.argv[sys.argv.index('--from') + 1]) if '--from' in sys.argv else 0.0
    a = render(total, t_from)
    write(path, a)
    print(path, f'{len(a) / SR:.1f} s')
