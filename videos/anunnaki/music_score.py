"""Original music bed for « Les Anunnaki », synthesised in code (no samples, no rights).

    python music_score.py out/music.wav [seconds] [--from S]

An archaeological documentary score with a Mesopotamian ceremonial colour, made to sit under the
narration: no melody that competes with the voice, the mids (350-2500 Hz) scooped, no impacts.
Instruments, all synthesised: a lyre (plucked strings, its partials dying faster than the
fundamental), frame drums (a soft low « doum », a muffled rim « tek »), low drones, wordless female
voices (formant synthesis, « ah » melting into « oo »), a breathy reed flute, low bowed strings.
D minor colours throughout; no augmented seconds (no « oriental » cliché).

Four layers, following the film (times are narration time; music.py starts the bed after the intro):
  1  Le mystère          act 1        sparse: distant drones, a breath of air, a lyre note now and then,
                                       a faint flute far away; low strings appear near the end
  2  Les dieux anciens   acts 2-3     deeper: slow frame drums (one doum a bar), low strings in chords,
                                       wordless voices held on chord tones, lyre arpeggios
  3  La civilisation     act 4 and act 5 up to the astronomy: majestic and rhythmic, D Dorian
                                       (B natural): a steady lyre ostinato, doum-tek patterns, fuller strings
  4  Les questions       act 5 from « astronomie » to the end of the voiced outro: thin and dark again,
                                       unresolved chords, a rare distant drum; ends on an open D fifth that
                                       leads into the channel sting (D major) on the end screen
Every change is a slow crossfade (about 10 s); nothing starts or stops abruptly.
"""
import sys
import numpy as np
from scipy.signal import fftconvolve, lfilter, butter, sosfilt

SR = 44100
BPM = 66
BEAT = 60 / BPM
BAR = 4 * BEAT
ACTS = [59.533, 38.133, 70.167, 40.633, 65.700]          # acts 1-5 as rendered (out/actN.mp4)
START = np.concatenate([[0], np.cumsum(ACTS)])
T1 = START[1]                     # act 2: the Anunnaki
T2 = START[3]                     # act 4: the me, kingship, the cities
T3 = START[4] + 50.5              # act 5, « astronomie… système sexagésimal »: toward the open questions
OUTRO_V = 31.7                    # act 6: the voiced outro up to the end screen
END = START[5] + OUTRO_V
rng = np.random.default_rng(2600)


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
def lyre(note, vel, decay=1.6):
    """Gut-strung lyre: a warm pluck, upper partials fading first, a little wooden body."""
    n = int(decay * 2.5 * SR)
    t = np.arange(n) / SR
    f = midi(note)
    out = np.zeros(n)
    for k in range(1, 9):
        fk = f * k * (1 + 0.0004 * k * k)
        if fk > 6000:
            break
        amp = (1 / k ** 1.2) * (0.55 + 0.45 * np.sin(k * 1.1))
        out += amp * np.sin(2 * np.pi * fk * t + rng.uniform(0, 6.28)) * np.exp(-t * (0.6 + k * 0.9) / decay)
    body = lp(rng.normal(0, 1, n) * np.exp(-t / 0.008), 900) * 0.4
    return lp(out + body, 4800) * env(n, 0.003, 0.4) * vel


def drone(notes, dur):
    n = int((dur + 3) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for note in notes:
        f = midi(note)
        for det in (-0.06, 0.0, 0.07):
            ff = f * 2 ** (det / 12)
            out += np.sin(2 * np.pi * ff * t) + 0.3 * np.sin(2 * np.pi * 2 * ff * t) + 0.1 * np.sin(2 * np.pi * 3 * ff * t)
    out *= (0.82 + 0.18 * np.sin(2 * np.pi * t / 7.3)) / (len(notes) * 3)
    return out * env(n, min(3.0, dur * 0.4), 3.0)


def strings(notes, dur, vel, bright=900):
    """A low string section: detuned saws per note, slow bow, a dark filter."""
    n = int((dur + 2.5) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for note in notes:
        for det in (-0.09, 0.02, 0.1):
            f = midi(note) * 2 ** (det / 12) * (1 + 0.002 * np.sin(2 * np.pi * (4.6 + det) * t))
            ph = 2 * np.pi * np.cumsum(f) / SR + rng.uniform(0, 6.28)
            out += sum(np.sin(k * ph) / k for k in range(1, 7))
    out = lp(lp(out, bright), bright * 1.5) / (len(notes) * 3)
    return out * env(n, 2.2, 2.5) * vel


FORMANTS = {'a': [(800, 80, 1.0), (1150, 90, 0.5), (2900, 120, 0.12)],
            'o': [(450, 70, 1.0), (800, 80, 0.35), (2830, 100, 0.06)],
            'u': [(325, 50, 1.0), (700, 60, 0.2), (2530, 140, 0.04)]}


def _reson(x, f, bw):
    r = np.exp(-np.pi * bw / SR)
    th = 2 * np.pi * f / SR
    return lfilter([1 - r], [1, -2 * r * np.cos(th), r * r], x)


def voice(note, dur, vel, v0='a', v1='u'):
    """A wordless female voice: a breathy glottal source through formants that drift from one
    vowel to another; slow vibrato; a long swell."""
    n = int((dur + 2.0) * SR)
    t = np.arange(n) / SR
    f = midi(note) * (1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.8) / 1.5, 0, 1))
    ph = np.cumsum(f) / SR
    src = 2 * (ph % 1) - 1                                   # a sawtooth glottal pulse, softened
    src = lp(src, 2200) + rng.normal(0, 1, n) * 0.18         # breath
    half = n // 2
    a, b = np.zeros(n), np.zeros(n)
    for (fa, ba, ga) in FORMANTS[v0]:
        a += _reson(src, fa, ba) * ga
    for (fb, bb, gb) in FORMANTS[v1]:
        b += _reson(src, fb, bb) * gb
    m = np.clip((t - dur * 0.35) / (dur * 0.4), 0, 1)
    out = a * (1 - m) + b * m
    return out / (np.abs(out).max() + 1e-9) * env(n, min(2.5, dur * 0.45), 2.0) * vel


def flute(note, dur, vel):
    """A breathy reed flute held far away: mostly air, a soft tone, a late vibrato."""
    n = int((dur + 1.5) * SR)
    t = np.arange(n) / SR
    f = midi(note) * (1 + 0.004 * np.sin(2 * np.pi * 4.8 * t) * np.clip((t - 1.0) / 1.0, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.18 * np.sin(2 * ph) + 0.06 * np.sin(3 * ph)
    breath = _reson(rng.normal(0, 1, n), midi(note), midi(note) * 0.3) * 0.06 + lp(rng.normal(0, 1, n), 5000) * 0.05
    return (tone * 0.8 + breath / (np.abs(breath).max() + 1e-9) * 0.5) * env(n, 1.2, 1.4) * vel


def drum(vel, low=True):
    """Frame drum: « doum » (a low skin thud, its pitch falling) or « tek » (a muffled rim)."""
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    if low:
        f = 58 + 40 * np.exp(-t / 0.04)
        body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.35)
        skin = lp(rng.normal(0, 1, n) * np.exp(-t / 0.02), 500) * 0.4
        return (body + skin) * vel
    tap = lp(rng.normal(0, 1, n) * np.exp(-t / 0.018), 1800)
    return (tap * 2.2 + np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.06) * 0.25) * vel


def air(dur):
    n = int(dur * SR)
    x = lp(lp(rng.normal(0, 1, n), 600), 600)
    t = np.arange(n) / SR
    return x * (0.6 + 0.4 * np.sin(2 * np.pi * t / 13.0)) * 0.6


# ------------------------------------------------------------------ harmony (one chord every two bars)
# 1 mystery: D minor, open voicings
H1 = [[38, 50, 57], [38, 50, 57], [34, 46, 53], [36, 48, 55]]
S1 = [[50, 57, 62], [50, 57, 65], [46, 53, 62], [48, 55, 62]]
# 2 gods: D minor / Bb / G minor / A (no third), deeper
H2 = [[38, 50, 57], [34, 46, 53], [43, 55, 62], [45, 57, 64]]
S2 = [[38, 50, 57, 62], [34, 46, 53, 62], [31, 43, 50, 58], [33, 45, 52, 57]]
V2 = [69, 70, 67, 69]
# 3 civilisation: D Dorian, majestic: Dm - C - G/B - Dm(add9)
H3 = [[38, 50, 57], [36, 48, 55], [35, 47, 55], [38, 50, 57]]
S3 = [[38, 50, 57, 62, 65], [36, 48, 55, 60, 64], [35, 47, 55, 59, 62], [38, 50, 57, 62, 64]]
V3 = [69, 67, 67, 69]
OST3 = [[62, 69, 74, 69, 65, 69, 74, 69], [60, 67, 72, 67, 64, 67, 72, 67],
        [59, 67, 71, 67, 62, 67, 71, 67], [62, 69, 74, 69, 64, 69, 76, 69]]
# 4 questions: Dm(add9) - Bbmaj7(#11) - Gm6 - Asus4, never resolved
H4 = [[38, 50, 57], [34, 46, 53], [43, 55, 62], [45, 57, 64]]
S4 = [[38, 50, 57, 64], [34, 46, 53, 57, 64], [31, 43, 50, 52, 58], [33, 45, 50, 52, 57]]
PENT = [62, 65, 67, 69, 72, 74]


def layer_gains(t):
    """How much of each section sounds at time t: slow crossfades of about 10 s."""
    def ramp(x, a, w=10.0):
        return float(np.clip((x - a + w / 2) / w, 0, 1))
    g2 = ramp(t, T1)
    g3 = ramp(t, T2)
    g4 = ramp(t, T3)
    s1 = 1 - g2
    s2 = g2 * (1 - g3)
    s3 = g3 * (1 - g4)
    s4 = g4
    return s1, s2, s3, s4


def render(total, t_from=0.0):
    n = int((total + 12) * SR)
    L, R = np.zeros(n), np.zeros(n)

    def add(sig, at, pan=0.0, g=1.0):
        s = int(at * SR)
        e = min(n, s + len(sig))
        if e <= s or s < 0 or g <= 1e-4:
            return
        L[s:e] += sig[:e - s] * g * np.sqrt(0.5 - pan / 2)
        R[s:e] += sig[:e - s] * g * np.sqrt(0.5 + pan / 2)

    add(air(total + 12), 0, -0.4, 0.05)
    add(air(total + 12), 0, 0.4, 0.05)
    step = 2 * BAR
    stop = min(total, END)
    t, i = 0.0, 0
    while t < stop - 1:
        s1, s2, s3, s4 = layer_gains(t + step / 2)
        k = i % 4
        # drones under everything
        for g, H in ((s1, H1), (s2, H2), (s3, H3), (s4, H4)):
            add(drone(H[k], step + 1.5), t, 0, 0.42 * g)
        # 1 mystery: a lone lyre note or two, a faraway flute every few chords, strings arriving late
        if s1 > 0.01:
            for _ in range(rng.integers(1, 3)):
                add(lyre(rng.choice(PENT), 0.09), t + rng.uniform(0.5, step - 1), rng.uniform(-0.5, 0.5), s1)
            if i % 3 == 2:
                add(flute(rng.choice([74, 77, 81]), step * 0.8, 0.035), t + 1.0, rng.uniform(-0.6, 0.6), s1)
            late = float(np.clip((t - (T1 - 25)) / 15, 0, 1))
            add(strings(S1[k], step + 1, 0.16), t, 0, s1 * late)
        # 2 the gods: doum each bar, strings in chords, a held voice, a slow lyre arpeggio
        if s2 > 0.01:
            add(strings(S2[k], step + 1, 0.20), t, 0, s2)
            for b in range(2):
                add(drum(0.30), t + b * BAR, -0.1, s2)
                add(drum(0.07, low=False), t + b * BAR + 2.5 * BEAT, 0.3, s2)
            if i % 2 == 0:
                add(voice(V2[k] + (5 if i % 4 == 0 else 0), step * 1.6, 0.05, 'a', 'u'), t + 0.4, -0.25, s2)
                add(voice(V2[k] + 5, step * 1.4, 0.03, 'o', 'a'), t + 2.0, 0.3, s2)
            for j, nt in enumerate([H2[k][1] + 24, H2[k][2] + 12, H2[k][1] + 36, H2[k][2] + 24]):
                add(lyre(nt, 0.06), t + BAR + j * BEAT * 0.75, 0.4, s2)
        # 3 civilisation: the lyre ostinato in eighths, doum-tek, fuller strings, voices on top
        if s3 > 0.01:
            add(strings(S3[k], step + 1, 0.24, bright=1100), t, 0, s3)
            for b in range(2):
                bt = t + b * BAR
                add(drum(0.32), bt, -0.1, s3)
                add(drum(0.08, low=False), bt + BEAT, 0.3, s3)
                add(drum(0.18), bt + 2 * BEAT, -0.1, s3)
                add(drum(0.08, low=False), bt + 3 * BEAT, 0.3, s3)
                add(drum(0.05, low=False), bt + 3.5 * BEAT, 0.35, s3)
                for j, nt in enumerate(OST3[k]):
                    add(lyre(nt, 0.055 if j % 2 else 0.075, 1.1), bt + j * BEAT / 2, -0.35 + 0.1 * (j % 2), s3)
            if i % 2 == 1:
                add(voice(V3[k] + 12, step * 1.5, 0.05, 'a', 'o'), t + 0.5, 0.25, s3)
        # 4 the open questions: thin strings, a held voice low, a rare distant doum and flute
        if s4 > 0.01:
            add(strings(S4[k], step + 1, 0.15, bright=700), t, 0, s4)
            if i % 2 == 0:
                add(drum(0.16), t + 0.2, 0.0, s4)
                add(voice(S4[k][-1] + 12, step * 1.3, 0.035, 'u', 'o'), t + 1.5, -0.2, s4)
            if i % 3 == 1:
                add(flute(rng.choice([74, 76, 69]), step * 0.7, 0.03), t + 2.0, 0.5, s4)
            add(lyre(rng.choice(PENT), 0.05), t + rng.uniform(1, step - 1), rng.uniform(-0.5, 0.5), s4)
        t += step
        i += 1
    if total >= END - 1:                                   # an open D fifth held, into the channel sting
        add(drone([38, 45, 50], 7.0), t, 0, 0.42)
        add(strings([38, 45, 50, 57], 6.0, 0.14, bright=700), t, 0, 1.0)
        add(lyre(62, 0.06), t + 1.0, 0.2)

    # space: a long, dark hall
    m = int(4.0 * SR)
    tt = np.arange(m) / SR
    irs = []
    for d in (0.013, 0.019):
        ir = rng.normal(0, 1, m) * np.exp(-tt / 1.4)
        ir = lp(ir, 3500)
        ir[:int(d * SR)] = 0
        irs.append(ir / np.sqrt((ir ** 2).sum()))
    L, R = 0.65 * L + 0.55 * fftconvolve(L, irs[0])[:n], 0.65 * R + 0.55 * fftconvolve(R, irs[1])[:n]
    # room for the narrator: scoop 350-2500 Hz by about 7 dB, roll off the top
    sos = butter(2, [350, 2500], 'bandpass', fs=SR, output='sos')
    L, R = L - 0.55 * sosfilt(sos, L), R - 0.55 * sosfilt(sos, R)
    L, R = lp(L, 7500), lp(R, 7500)
    out = np.stack([L, R], 1)
    out = out[int(t_from * SR):]
    fin = int(4 * SR)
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
