"""Original music bed for « Les Aïnous », synthesised in code (no samples, no rights).

    python music_score.py out/music.wav [seconds] [--from S]

A northern, open-air bed under the narration, not a tune: a low drone pad that changes chord every
two bars, cold wind over it, and two colours drawn from the Ainu instruments without copying any
melody: a five-string plucked zither on open strings (tonkori-like: no frets, so the same few notes
return in short figures), and now and then a soft mouth-harp twang (mukkuri-like) far in the back.
Two moods only, the change at the film's turn:
  A  acts 1-8    the land and the people: D major pentatonic (D E G A B), open fifths, airy.
  B  acts 9-12   the Matsumae monopoly, the wars, the assimilation: D minor pentatonic (D F G A C),
                 lower and darker, a slow frame-drum heartbeat, a low bowed line, the zither rarer.
  A  acts 13-14  « Renaître de ses cendres » and the channel outro: the first mood returns and ends on an
                 open D fifth held after « Merci d’avoir regardé », leading into the end-screen sting (D major).
Times are narration time (music.py starts the bed after the intro).
"""
import sys
import numpy as np
from scipy.signal import fftconvolve, lfilter

SR = 44100
BPM = 64
BEAT = 60 / BPM
BAR = 4 * BEAT
# acts 1-14 as rendered (act 14 is the AX Lab outro: 31.7 s of voice, then the 10 s end screen)
ACTS = [54.77, 77.6, 75.27, 87.4, 67.87, 110.93, 95.33, 75.03, 118.33, 81.17, 88.77, 124.17, 49.27, 41.7]
OUTRO_SCREEN = 10.0
START = np.concatenate([[0], np.cumsum(ACTS)])
TURN = START[8]                   # act 9: the Matsumae monopoly
BACK = START[12]                  # act 13: the revival
END = START[14] - OUTRO_SCREEN    # the bed runs under the outro's voice; the D fifth is held into the end screen
rng = np.random.default_rng(1869)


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


# ------------------------------------------------------------------ instruments
def zither(note, vel, decay=1.3):
    """Open-string plucked zither: a thin, slightly nasal string (strong 2nd and 3rd partials),
    plucked near the end, a hollow wooden body that knocks softly."""
    n = int(decay * 2.6 * SR)
    t = np.arange(n) / SR
    f = midi(note)
    out = np.zeros(n)
    for k in range(1, 12):
        fk = f * k * (1 + 0.0006 * k * k)
        if fk > 7000:
            break
        amp = (1 / k ** 0.9) * (0.5 + 0.5 * abs(np.sin(k * 0.45)))
        out += amp * np.sin(2 * np.pi * fk * t + rng.uniform(0, 6.28)) * np.exp(-t * (0.8 + k * 1.1) / decay)
    knock = lp(rng.normal(0, 1, n) * np.exp(-t / 0.005), 600) * 0.5
    body = lfilter([1], [1, -1.97 * np.cos(2 * np.pi * 190 / SR), 0.97], knock) * 0.02
    return lp(out + body, 4200) * env(n, 0.002, 0.4) * vel


def harp(note, dur, vel):
    """Mouth-harp twang: a buzzy reed on one low note whose resonance slides slowly (the mouth
    changing shape), very soft and far away."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = midi(note)
    ph = 2 * np.pi * f * t
    buzz = np.sign(np.sin(ph)) * 0.5 + np.sin(ph)
    out = np.zeros(n)
    centre = 500 + 400 * np.sin(2 * np.pi * t / dur * 1.5 + rng.uniform(0, 6.28)) ** 2
    for k in range(1, 16):                                 # a formant sweeping over the harmonics
        fk = f * k
        out += np.sin(k * ph) / k * np.exp(-((fk - centre) / 160) ** 2) * 3 + np.sin(k * ph) / k ** 2 * 0.2
    out = out * 0.7 + buzz * 0.03
    return lp(out, 2200) * env(n, 0.01, dur * 0.6) * np.exp(-t / (dur * 0.6)) * vel


def drone(notes, dur):
    """Low drone pad: detuned sines with a slow breath."""
    n = int((dur + 3) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for note in notes:
        f = midi(note)
        for det in (-0.07, 0.0, 0.08):
            ff = f * 2 ** (det / 12)
            out += np.sin(2 * np.pi * ff * t) + 0.3 * np.sin(2 * np.pi * 2 * ff * t) + 0.1 * np.sin(2 * np.pi * 3 * ff * t)
    out *= (0.8 + 0.2 * np.sin(2 * np.pi * t / 6.7)) / (len(notes) * 3)
    return out * env(n, min(2.5, dur * 0.4), 2.5)


def bowed(note, dur, vel):
    """Low bowed line (mood B): slow attack, dark, a light vibrato."""
    n = int((dur + 1.2) * SR)
    t = np.arange(n) / SR
    f = midi(note) * (1 + 0.003 * np.sin(2 * np.pi * 4.8 * t) * np.clip(t - 0.5, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    out = lp(sum(np.sin(k * ph) / k for k in range(1, 9)), 800)
    return out * env(n, 0.8, 1.2) * vel


def drum(vel):
    """Frame drum, struck softly with a padded stick: a low thud with a pitch drop."""
    n = int(0.7 * SR)
    t = np.arange(n) / SR
    f = 62 + 40 * np.exp(-t / 0.03)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.25)
    skin = lp(rng.normal(0, 1, n) * np.exp(-t / 0.01), 1200) * 0.3
    return (body + skin) * vel


def wind(dur):
    """Cold wind: band-limited noise whose colour and level drift slowly."""
    n = int(dur * SR)
    x = rng.normal(0, 1, n)
    t = np.arange(n) / SR
    a = lp(lp(x, 900), 900)
    b = lp(lp(rng.normal(0, 1, n), 300), 300) * 2.2
    mix = 0.5 + 0.5 * np.sin(2 * np.pi * t / 17.0)
    return (a * mix + b * (1 - mix)) * (0.55 + 0.45 * np.sin(2 * np.pi * t / 9.3 + 1.0) ** 2) * 0.6


# chord beds, one every two bars
BED_A = [[38, 50, 57, 62], [43, 50, 55, 59], [40, 47, 52, 57], [38, 45, 50, 57]]       # D5  G(add)  Em7-ish  D5
BED_B = [[38, 50, 53, 57], [34, 46, 53, 58], [36, 48, 55, 60], [33, 45, 52, 57]]       # Dm  Bb  C  Am (no thirds held long)
# zither figures on the open strings (the same five strings, so the figures rhyme with each other)
STR_A = [62, 64, 67, 69, 71]
STR_B = [62, 65, 67, 69, 72]
FIGS = [[0, 2, 3, 2], [3, 2, 0], [0, 3, 4, 3, 2], [2, 0, 2], [4, 3, 2, 0]]


def render(total, t_from=0.0):
    n = int((total + 12) * SR)
    L, R = np.zeros(n), np.zeros(n)

    def add(sig, at, pan=0.0, g=1.0):
        s = int(at * SR)
        e = min(n, s + len(sig))
        if e <= s or s < 0:
            return
        L[s:e] += sig[:e - s] * g * np.sqrt(0.5 - pan / 2)
        R[s:e] += sig[:e - s] * g * np.sqrt(0.5 + pan / 2)

    add(wind(total + 12), 0, -0.4, 0.07)
    add(wind(total + 12), 0, 0.4, 0.07)
    step = 2 * BAR
    t, i, last, fig = 0.0, 0, None, 0
    while t < min(total, END) - 2:
        mood = 'B' if TURN <= t < BACK else 'A'
        if mood != last:
            i, last = 0, mood
        bed = (BED_A if mood == 'A' else BED_B)[i % 4]
        add(drone(bed, step + 1.5), t, 0, 0.55)
        strings = STR_A if mood == 'A' else STR_B
        # the zither: a short figure every other chord in A, every fourth in B
        if i % (2 if mood == 'A' else 4) == 1:
            f = FIGS[fig % len(FIGS)]
            fig += 1
            s0 = t + BAR * rng.uniform(0.3, 0.9)
            pan = rng.uniform(-0.45, 0.45)
            for j, k in enumerate(f):
                add(zither(strings[k], 0.085 * (1 - 0.12 * j), 1.4), s0 + j * BEAT * 0.5 * rng.uniform(0.92, 1.12), pan)
        # the mouth harp, rare and far: once every eight chords, only in the first mood
        if mood == 'A' and i % 8 == 5:
            add(harp(38, 5.5, 0.05), t + BAR * 0.5, rng.choice([-0.55, 0.55]))
        if mood == 'B':
            for b in range(2):                         # a heartbeat drum, one soft stroke a bar
                add(drum(0.10 if b == 0 else 0.07), t + b * BAR, -0.1)
            if i % 2 == 0:
                add(bowed(bed[0] + 12, step * 0.9, 0.09), t + 0.4, 0.15)
        t += step
        i += 1
    if total >= END - 2:
        add(drone([38, 45, 50, 57], 11.0), t, 0, 0.55)                  # the open D fifth, held
        add(zither(62, 0.09, 2.4), t + 1.2, 0.2)
        add(zither(69, 0.07, 2.4), t + 2.1, -0.2)

    m = int(3.2 * SR)
    tt = np.arange(m) / SR
    irs = []
    for d in (0.012, 0.017):
        ir = rng.normal(0, 1, m) * np.exp(-tt / 1.1)
        ir[:int(d * SR)] = 0
        irs.append(ir / np.sqrt((ir ** 2).sum()))
    L, R = 0.7 * L + 0.5 * fftconvolve(L, irs[0])[:n], 0.7 * R + 0.5 * fftconvolve(R, irs[1])[:n]
    L, R = lp(L, 2600), lp(R, 2600)                          # dark and soft: nothing bright under the voice
    out = np.stack([L, R], 1)[int(t_from * SR):]
    fin = int(4 * SR)
    out[:fin] *= np.linspace(0, 1, fin)[:, None]
    fade = int(6 * SR)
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
    total = float(sys.argv[2]) if len(sys.argv) > 2 and not sys.argv[2].startswith('--') else END + 8
    t_from = float(sys.argv[sys.argv.index('--from') + 1]) if '--from' in sys.argv else 0.0
    a = render(total, t_from)
    write(path, a)
    print(path, f'{len(a) / SR:.1f} s')
