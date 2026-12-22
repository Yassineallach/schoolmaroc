"""Original music for « Samouraïs », synthesised in code (no samples, no rights).

    python music_score.py card2 out/card2_music.wav      # the cue for chapter card II alone
    python music_score.py card3 out/card3_music.wav      # the cue for chapter card III alone
    python music_score.py card4 out/card4_music.wav      # the cue for chapter card IV alone
    python music_score.py card5 out/card5_music.wav      # the cue for chapter card V alone

Colours drawn from Japanese instruments without copying any melody: a breathy end-blown bamboo flute
(shakuhachi-like, notes bent up into place), a plucked thirteen-string zither (koto-like), a deep
barrel drum (ôdaiko-like), a low drone and night wind. Scale: the « in » scale on D (D Eb G A Bb),
the hushed, unresolved sound of the night.

Chapter cards have no voice, so each has its own cue, timed to its seconds:
  card II « Les ninjas »  (end of act 5): the war bed falls away; one deep drum stroke as the painting
                          soaks in, the flute alone while the title is written, the zither stepping
                          down at the end and ringing into act 6. Hushed, tense, unresolved.
  card III « Les grands samouraïs » (end of act 12): out of the shadows into daylight; a drum roll
                          lands with the helmets, the flute climbs the bright yo scale like a banner
                          being raised, the zither answers in fifths. Proud, open, resolved.
"""
import sys
import numpy as np
from scipy.signal import fftconvolve, lfilter

SR = 44100
rng = np.random.default_rng(1600)
IN_D = [62, 63, 67, 69, 70, 74]          # D Eb G A Bb D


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


def bp(x, fc, q=4.0):
    w = 2 * np.pi * fc / SR
    a = np.sin(w) / (2 * q)
    b0, b2, a0, a1, a2 = a, -a, 1 + a, -2 * np.cos(w), 1 - a
    return lfilter([b0 / a0, 0, b2 / a0], [1, a1 / a0, a2 / a0], x)


# ------------------------------------------------------------------ instruments
def flute(note, dur, vel, bend=1.0, fall=0.0):
    """End-blown bamboo flute: a soft hollow tone (weak upper partials) with a lot of breath; the note
    is reached from below (bend semitones, as the player lifts the chin), the vibrato comes late, the
    breath swells at the attack; `fall` bends the end of the note down."""
    n = int((dur + 0.4) * SR)
    t = np.arange(n) / SR
    rise = np.clip(t / 0.28, 0, 1) ** 0.6
    drop = np.clip((t - dur * 0.75) / (dur * 0.25), 0, 1) ** 2 * fall
    vib = 0.18 * np.sin(2 * np.pi * 5.0 * t) * np.clip((t - dur * 0.45) / 0.6, 0, 1)
    semis = -bend * (1 - rise) + vib * 0.1 - drop
    f = midi(note) * 2 ** (semis / 12)
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph) + 0.03 * np.sin(4 * ph)
    breath = bp(rng.normal(0, 1, n), midi(note) * 2, 2.5) * 0.9 + bp(rng.normal(0, 1, n), 2500, 0.8) * 0.25
    puff = np.exp(-t / 0.12) * 1.8 + 0.35                       # the breath is loudest as the note starts
    swell = 0.55 + 0.45 * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 0.7
    out = (tone * 0.8 + breath * puff * 0.35) * swell
    return lp(out, 3200) * env(n, 0.06, 0.35) * vel


def koto(note, vel, decay=1.6, bend=0.0):
    """Plucked silk-string zither: bright pluck, long ring; `bend` presses the string a little sharp
    just after the pluck and lets it fall back, as koto players do."""
    n = int(decay * 3 * SR)
    t = np.arange(n) / SR
    f0 = midi(note) * 2 ** ((bend * np.exp(-((t - 0.35) / 0.25) ** 2)) / 12)
    out = np.zeros(n)
    for k in range(1, 14):
        fk = f0 * k * (1 + 0.0004 * k * k)
        if fk.max() > 9000:
            break
        amp = (1 / k) * (0.4 + 0.6 * abs(np.sin(k * 0.9)))
        out += amp * np.sin(2 * np.pi * np.cumsum(fk) / SR + rng.uniform(0, 6.28)) * np.exp(-t * (0.6 + k * 0.9) / decay)
    pick = lp(rng.normal(0, 1, n) * np.exp(-t / 0.004), 3000) * 0.3
    return lp(out + pick, 5000) * env(n, 0.001, 0.5) * vel


def odaiko(vel):
    """Deep barrel drum struck once: a very low thud with a pitch drop, a long dark body and the skin's
    slap on top."""
    n = int(3.0 * SR)
    t = np.arange(n) / SR
    f = 46 + 38 * np.exp(-t / 0.05)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.9)
    over = np.sin(2 * np.pi * np.cumsum(f * 2.3) / SR) * np.exp(-t / 0.18) * 0.25
    slap = lp(rng.normal(0, 1, n) * np.exp(-t / 0.012), 1500) * 0.35
    return (body + over + slap) * vel


def drone(notes, dur, a=2.0, r=2.5):
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for note in notes:
        f = midi(note)
        for det in (-0.06, 0.0, 0.07):
            ff = f * 2 ** (det / 12)
            out += np.sin(2 * np.pi * ff * t) + 0.25 * np.sin(2 * np.pi * 2 * ff * t)
    out *= (0.85 + 0.15 * np.sin(2 * np.pi * t / 5.3)) / (len(notes) * 3)
    return out * env(n, a, r)


def wind(dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = lp(lp(rng.normal(0, 1, n), 700), 700)
    return x * (0.6 + 0.4 * np.sin(2 * np.pi * t / 7.1) ** 2) * env(n, 1.5, 2.0)


def rain(dur):
    """Steady rain: a soft bright bed and single drops ticking on straw and puddles."""
    n = int(dur * SR); x = rng.normal(0, 1, n); x = lp(x - lp(x, 1200), 5200) * 0.35
    for at in rng.uniform(0, dur - 0.1, int(dur * 26)):
        i = int(at * SR); m = min(n - i, int(0.05 * SR)); k = np.arange(m) / SR
        x[i:i + m] += rng.uniform(0.1, 0.7) * np.sin(2 * np.pi * rng.uniform(1300, 3600) * k) * np.exp(-k / 0.007)
    return x * env(n, 1.2, 2.5)


def insects(dur):
    """A bell cricket somewhere in a night garden: slow trills with long silences."""
    n = int(dur * SR); t = np.arange(n) / SR
    trill = np.clip(np.sin(2 * np.pi * 11 * t), 0, 1) * np.clip(np.sin(2 * np.pi * t / 2.6), 0, 1) ** 0.7
    return np.sin(2 * np.pi * 3900 * t) * trill * env(n, 0.8, 2.0)


def level(a, target=-18.0, ceiling=0.8):
    """Every card at the same loudness (EBU R128); peaks are rounded off softly, never clipped."""
    import os, re, subprocess, tempfile
    for _ in range(3):
        f = tempfile.mktemp(suffix='.wav'); write(f, a)
        e = subprocess.run(['ffmpeg', '-i', f, '-af', 'ebur128', '-f', 'null', '-'], capture_output=True, text=True).stderr
        os.remove(f)
        a = a * 10 ** ((target - float(re.findall(r'I:\s+(-?[\d.]+) LUFS', e)[-1])) / 20)
        k = 0.5; m = np.abs(a); a = np.where(m > k, np.sign(a) * (k + (ceiling - k) * np.tanh((m - k) / (ceiling - k))), a)
    return a


class Track:
    def __init__(self, dur):
        self.n = int(dur * SR)
        self.L, self.R = np.zeros(self.n), np.zeros(self.n)

    def add(self, sig, at, pan=0.0, g=1.0):
        s = int(at * SR)
        e = min(self.n, s + len(sig))
        if e <= s or s < 0:
            return
        self.L[s:e] += sig[:e - s] * g * np.sqrt(0.5 - pan / 2)
        self.R[s:e] += sig[:e - s] * g * np.sqrt(0.5 + pan / 2)

    def finish(self, room=2.6, wet=0.45):
        m = int(room * SR)
        tt = np.arange(m) / SR
        out = []
        for ch, d in ((self.L, 0.013), (self.R, 0.019)):
            ir = rng.normal(0, 1, m) * np.exp(-tt / (room / 3))
            ir[:int(d * SR)] = 0
            ir /= np.sqrt((ir ** 2).sum())
            out.append(lp((1 - wet) * ch + wet * fftconvolve(ch, ir)[:self.n], 6000))
        a = np.stack(out, 1)
        return a / (np.abs(a).max() / 0.8)


# ------------------------------------------------------------------ chapter card II: « Les ninjas »
CARD2_LEN = 11.0      # from the end of act 5's narration (t=0) through the card, ringing into act 6


def card2():
    """t = 0 is the end of act 5's narration (act5.cue.total); the card's painting soaks in at 1.6 s,
    the title is written from about 3.0 s, the camera leaves for act 6 at 7.6 s."""
    tr = Track(CARD2_LEN + 2)
    tr.add(wind(CARD2_LEN), 0, -0.3, 0.10)
    tr.add(wind(CARD2_LEN), 0, 0.3, 0.10)
    tr.add(drone([38, 45], CARD2_LEN - 0.5, a=1.2, r=3.0), 0, 0, 0.30)          # D and A, very low: no third
    tr.add(insects(7.2), 0.2, 0.5, 0.035)                                       # the night garden
    tr.add(odaiko(0.38), 1.55, 0)                                               # the painting lands
    # the flute alone: up from A to Bb and back, settling on G, then the fall onto Eb
    tr.add(flute(69, 1.5, 0.26, bend=1.0), 2.25, 0.15)
    tr.add(flute(70, 0.55, 0.22, bend=0.6), 3.85, 0.15)
    tr.add(flute(67, 1.5, 0.25, bend=1.0), 4.45, 0.15)
    tr.add(flute(63, 1.4, 0.20, bend=1.0, fall=0.5), 6.05, 0.15)
    for j, at in enumerate([2.9, 3.12, 4.2, 4.42, 5.75, 5.97]):                 # two muffled steps, a pause, two steps
        tr.add(koto(50 if j % 2 else 57, 0.16, 0.16), at, -0.4 + 0.1 * j)
    # the zither steps down the scale, softly, as the card ends, and its last D rings into act 6
    for j, (note, at) in enumerate([(74, 5.3), (70, 5.75), (69, 6.2), (63, 6.65)]):
        tr.add(koto(note, 0.13 - 0.012 * j, 1.5, bend=0.5 if note == 63 else 0.0), at, -0.25)
    tr.add(koto(62, 0.13, 2.4), 7.45, -0.15)
    tr.add(odaiko(0.25), 7.45, 0)                                               # a soft second stroke: on to act 6
    a = tr.finish()
    fade = int(2.5 * SR)
    a[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return level(a)


# ------------------------------------------------------------------ chapter card III: « Les grands samouraïs »
CARD3_LEN = 11.0      # from the end of act 12's narration (t=0) through the card, ringing into act 13


def card3():
    """t = 0 is the end of act 12's narration (act12.cue.total); the four helmets soak in at 1.6 s,
    the title is written from about 3.0 s, the camera leaves for act 13 at 7.6 s.
    After the shadows of the ninja chapter, the warlords: the in scale lifts to the bright yo scale
    on D (D E G A B), open fifths, a gathering drum roll and a flute rising like a war banner."""
    tr = Track(CARD3_LEN + 2)
    tr.add(wind(CARD3_LEN), 0, -0.3, 0.06)
    tr.add(drone([38, 45, 50], CARD3_LEN - 0.5, a=1.0, r=3.0), 0, 0, 0.32)      # D A D: open, proud
    for k, at in enumerate([0.55, 0.85, 1.1, 1.3]):                            # the roll gathers...
        tr.add(odaiko(0.25 + 0.12 * k), at, 0)
    tr.add(odaiko(0.8), 1.55, 0)                                                # ...and lands with the helmets
    # the flute climbs the yo scale and holds high: D E G A, then up to D and B, settling on A
    for note, dur, at in [(62, 0.5, 2.2), (64, 0.5, 2.7), (67, 0.5, 3.2), (69, 1.3, 3.7),
                          (74, 1.0, 5.0), (71, 0.5, 6.0), (69, 1.6, 6.5)]:
        tr.add(flute(note, dur, 0.36, bend=0.5), at, 0.15)
    tr.add(flute(67, 1.0, 0.18, bend=0.3), 5.0, -0.25)                          # a second flute a fifth below the high D
    for at, v in [(3.7, 0.45), (5.0, 0.75), (6.5, 0.5)]:                        # the drum lifts each step of the climb
        tr.add(odaiko(v), at, 0)
    # the zither answers in rising pairs of fifths
    for j, (note, at) in enumerate([(50, 3.0), (57, 3.2), (55, 4.6), (62, 4.8), (57, 6.0), (64, 6.2)]):
        tr.add(koto(note, 0.22, 1.6), at, -0.25)
    tr.add(koto(62, 0.14, 2.6), 7.45, -0.15)
    tr.add(odaiko(0.6), 7.45, 0)                                                # on to act 13
    tr.add(odaiko(0.35), 7.8, 0)
    a = tr.finish()
    fade = int(2.5 * SR)
    a[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return level(a)


# ------------------------------------------------------------------ chapter card IV: « Les rônine »
CARD4_LEN = 11.0      # from the end of act 18's narration (t=0) through the card, ringing into act 19


def card4():
    """t = 0 is the end of act 18's narration (act18.cue.total); the lone walker in the rain soaks in at
    1.6 s, the title is written from about 3.0 s, the camera leaves for act 19 at 7.6 s.
    After the bright warlords, the masterless men: back to the in scale on E (E F A B C), a thin drone
    with no fifth, rain-like wind on both sides, one soft drum stroke and a flute that wanders down."""
    tr = Track(CARD4_LEN + 2)
    tr.add(rain(CARD4_LEN), 0, -0.6, 0.11)                                     # rain on the road
    tr.add(rain(CARD4_LEN), 0, 0.6, 0.11)
    tr.add(drone([40, 52], CARD4_LEN - 0.5, a=1.5, r=3.0), 0, 0, 0.26)          # E and E: alone
    tr.add(odaiko(0.22), 1.55, 0)                                               # the painting lands, softly
    # the flute wanders: B, C (a sigh), A, then down to F and a long E that falls away
    for note, dur, at, fall in [(71, 1.2, 2.2, 0.0), (72, 0.5, 3.5, 0.0), (69, 1.2, 4.1, 0.0),
                                (65, 0.6, 5.4, 0.0), (64, 1.8, 6.1, 0.6)]:
        tr.add(flute(note, dur, 0.23, bend=0.8, fall=fall), at, 0.15)
    # the zither: single plucks, far apart, like footsteps
    for j, (note, at) in enumerate([(52, 2.9), (57, 4.4), (53, 5.9)]):
        tr.add(koto(note, 0.11, 1.8, bend=0.4 if note == 53 else 0.0), at, -0.25)
    tr.add(koto(52, 0.13, 2.6), 7.45, -0.15)
    tr.add(odaiko(0.15), 7.45, 0)                                                # on to act 19
    a = tr.finish()
    fade = int(2.5 * SR)
    a[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return level(a)


def bell(note, vel, dur=9.0):
    """Great hanging temple bell (bonshô-like), struck with a log: a dull knock, a deep hum and slightly
    mistuned pairs of partials that beat slowly against each other as it dies away."""
    n = int(dur * SR); t = np.arange(n) / SR; f = midi(note); x = np.zeros(n)
    for r, a, tau in [(0.5, 0.55, 6.0), (1.0, 1.0, 5.0), (1.19, 0.35, 3.2), (1.71, 0.35, 2.2), (2.0, 0.3, 1.9),
                      (2.74, 0.2, 1.1), (3.76, 0.12, 0.6), (5.1, 0.07, 0.35)]:
        for d in (-0.35, 0.35):
            x += 0.5 * a * np.sin(2 * np.pi * (f * r + d) * t + rng.uniform(0, 6.28)) * np.exp(-t / tau)
    x += 0.5 * lp(rng.normal(0, 1, n), 300) * np.exp(-t / 0.05)                 # the log's knock
    return vel * x * env(n, 0.006, 1.5)


def chant(note, dur, vel, beat=0.72):
    """A few monks reciting on one low note: buzzing voices, each a little off, shaped by the vowels
    « o » and « a », one syllable per beat, no words."""
    n = int(dur * SR); t = np.arange(n) / SR; out = np.zeros(n)
    k = (t / beat).astype(int); ph = (t % beat) / beat
    syl = np.clip(ph / 0.12, 0, 1) * np.clip((1 - ph) / 0.18, 0, 1) * 0.7 + 0.3
    vow = lp((k % 4 == 2).astype(float), 6)                                     # every third syllable opens
    for v in range(5):
        f = midi(note) * 2 ** (rng.uniform(-9, 9) / 1200)
        vib = 1 + 0.004 * np.sin(2 * np.pi * rng.uniform(3.8, 5.0) * t + rng.uniform(0, 6.28))
        p = 2 * np.pi * np.cumsum(f * vib) / SR + rng.uniform(0, 6.28)
        src = sum(np.sin(h * p) / h for h in range(1, 26))
        o = bp(src, 400, 4) + 0.5 * bp(src, 780, 6) + 0.08 * bp(src, 2500, 6)
        a = bp(src, 650, 4) + 0.6 * bp(src, 1080, 6) + 0.10 * bp(src, 2500, 6)
        out += ((1 - vow) * o + vow * a) * syl
    out /= np.max(np.abs(out)) + 1e-9
    return vel * out * env(n, 1.2, 1.8)


# ------------------------------------------------------- chapter card V: « Les moines-guerriers »
CARD5_LEN = 11.0      # from the end of act 20's narration (t=0) through the card, ringing into act 21


def card5():
    """t = 0 is the end of act 20's narration (act20.cue.total); the warrior monk soaks in at 1.6 s, the
    title is written from about 3.0 s, the camera leaves for act 21 at 7.6 s.
    A mountain temple at dawn: the great bell as the painting lands, monks reciting low on D and A, then
    the war drum entering under the prayer, slow and heavier: holy men, armed."""
    tr = Track(CARD5_LEN + 2)
    tr.add(wind(CARD5_LEN), 0, -0.3, 0.07)                                      # mountain air
    tr.add(drone([38, 45], CARD5_LEN - 0.5, a=1.5, r=3.0), 0, 0, 0.20)
    tr.add(bell(50, 0.42), 1.5, 0.1)                                            # the temple bell
    tr.add(chant(38, 7.4, 0.32), 2.3, -0.3)                                     # monks on D...
    tr.add(chant(45, 6.0, 0.22), 3.75, 0.3)                                     # ...others join on A
    tr.add(chant(50, 6.7, 0.42), 3.03, 0.0)                                     # the younger voices, an octave higher
    tr.add(bell(62, 0.20, 7.0), 1.5, 0.1)                                       # the bell's bright upper ring
    for at, v in [(3.75, 0.35), (5.2, 0.5), (6.62, 0.65), (6.98, 0.4)]:         # the war drum, on the syllables
        tr.add(odaiko(v), at, 0)
    tr.add(flute(69, 1.0, 0.13, bend=0.8), 4.6, 0.2)                            # far off: A, then D
    tr.add(flute(74, 1.4, 0.13, bend=0.8), 5.8, 0.2)
    tr.add(odaiko(0.85), 7.45, 0)                                               # on to act 21
    tr.add(bell(50, 0.22, 5.4), 7.45, 0.1)
    a = tr.finish()
    fade = int(2.5 * SR)
    a[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return level(a)


CARD6_LEN = 10.0


def fuse(dur):
    """A slow match burning: a thin hiss with tiny random crackles."""
    n = int(dur * SR); t = np.arange(n) / SR
    x = rng.normal(0, 1, n); x = x - lp(x, 4500)
    out = 0.25 * x * (0.7 + 0.3 * np.sin(2 * np.pi * 0.7 * t))
    for at in rng.uniform(0.1, dur - 0.1, int(dur * 9)):
        i = int(at * SR); m = min(n - i, int(0.02 * SR))
        out[i:i + m] += rng.uniform(0.4, 1.3) * x[i:i + m] * np.exp(-np.arange(m) / (0.003 * SR))
    return out * env(n, 0.6, 0.8)


def musket(vel, dur=3.0):
    """One matchlock heard across a plain: a soft crack, a low boom, and the echo rolling off the hills."""
    n = int(dur * SR); t = np.arange(n) / SR
    x = lp(rng.normal(0, 1, n), 4500) * np.exp(-t / 0.045) * 1.9
    x += lp(rng.normal(0, 1, n), 800) * np.exp(-t / 0.22) * 2.6
    x += np.sin(2 * np.pi * np.cumsum(48 + 50 * np.exp(-t / 0.05)) / SR) * np.exp(-t / 0.25)
    dry = x.copy()
    for d, g in [(0.31, 0.30), (0.58, 0.2), (0.97, 0.13), (1.4, 0.08)]:
        k = int(d * SR); x[k:] += g * lp(dry[:n - k], 1200)
    return vel * x * env(n, 0.002, 0.8)


def card6():
    """t = 0 is the end of act 23's narration (act23.cue.total); the kneeling gunner soaks in at 1.6 s, the
    title is written from about 3.0 s, the camera leaves for act 24 at 7.6 s.
    A match cord hisses in the silence of dawn; under it foot soldiers march on small drum strokes and a
    low zither figure climbs (D Eb G A); everything holds its breath, then a volley rolls across the plain."""
    tr = Track(CARD6_LEN + 2)
    tr.add(wind(CARD6_LEN), 0, 0, 0.07)
    tr.add(drone([38, 45], CARD6_LEN - 0.5, a=1.5, r=3.0), 0, 0, 0.24)
    tr.add(fuse(6.9), 0.4, 0.25, 0.34)                                          # the match cord
    tr.add(odaiko(0.6), 1.55, 0)                                                # the painting lands
    for j in range(8):                                                          # the march: left, right...
        tr.add(odaiko(0.15 + 0.025 * j), 2.75 + j * 0.5, -0.3 if j % 2 else 0.3)
    for j, note in enumerate([50, 51, 55, 57, 50, 51, 55, 57]):             # ...and the zither climbs
        tr.add(koto(note, 0.26 + 0.02 * j, 1.2), 2.75 + j * 0.5, -0.2)
        tr.add(koto(note + 12, 0.13 + 0.015 * j, 0.9), 2.75 + j * 0.5, 0.2)
    for at, v, pan in [(7.42, 1.0, 0.1), (7.50, 0.65, 0.45), (7.58, 0.65, -0.3), (7.71, 0.45, 0.6)]:
        tr.add(musket(v), at, pan)                                              # the volley, on to act 24
    tr.add(odaiko(0.8), 7.45, 0)
    a = tr.finish()
    fade = int(2.5 * SR)
    a[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return level(a)


# ------------------------------------------------------------------ chapter card VII: « Le Tigre et le Dragon »
CARD7_LEN = 10.5      # from the end of act 26's narration (t=0) through the card, ringing into act 27


def blade(vel, dur=3.5):
    """A sword blow caught on an iron war fan: a hard click, then a high inharmonic ring."""
    n = int(dur * SR); t = np.arange(n) / SR
    out = np.zeros(n)
    for f, a, d in [(1180, 0.5, 0.9), (1870, 0.8, 0.7), (2760, 0.7, 0.5), (3910, 0.5, 0.32), (5230, 0.3, 0.2)]:
        out += a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / d) * (1 + 0.3 * np.sin(2 * np.pi * 6.5 * t))
    x = rng.normal(0, 1, n)
    out += 2.2 * (x - lp(x, 2500)) * np.exp(-t / 0.012)
    return vel * 0.3 * out


def card7():
    """t = 0 is the end of act 26's narration (act26.cue.total); the two lords soak in at 1.6 s, the title is
    written from about 3.0 s, the camera leaves for act 27 at 7.6 s.
    Two rivals, two voices. Left, the Dragon (Kenshin): a high clear flute. Right, the Tiger (Shingen): a deep
    drum and a low growling zither. They answer each other, closer and closer, and meet: the sword on the fan."""
    tr = Track(CARD7_LEN + 2)
    tr.add(wind(CARD7_LEN), 0, 0, 0.08)
    tr.add(drone([38, 45], CARD7_LEN - 0.5, a=1.2, r=3.0), 0, 0, 0.24)
    tr.add(odaiko(0.6), 1.55, 0)                                                # the painting lands
    # the Tiger: two heavy steps and a low bent note
    for at, notes in [(2.15, (38, 45)), (4.25, (38, 46)), (5.75, (38, 45))]:
        tr.add(odaiko(0.42), at, 0.45); tr.add(odaiko(0.3), at + 0.28, 0.45)
        for k, note in enumerate(notes):
            tr.add(koto(note + 12, 0.34, 1.1, bend=1.0), at + 0.28 * k, 0.5)
            tr.add(koto(note, 0.24, 1.3, bend=1.0), at + 0.28 * k, 0.5)
    # the Dragon: it rises and turns above him
    for note, dur, at in [(74, 0.35, 2.95), (75, 0.95, 3.25), (79, 0.35, 4.9), (81, 0.75, 5.2)]:
        tr.add(flute(note, dur, 0.40, bend=0.6), at, -0.5)
    # face to face: drum and flute together, faster and faster
    at, step = 6.3, 0.26
    for j in range(6):
        tr.add(odaiko(0.16 + 0.05 * j), at, 0.45 if j % 2 else -0.45)
        at += step; step *= 0.82
    tr.add(flute(82, 0.95, 0.32, bend=0.5), 6.42, -0.4)
    tr.add(odaiko(0.95), 7.42, 0)                                               # the blow
    tr.add(blade(2.4), 7.43, -0.05)
    tr.add(koto(50, 0.2, 2.6), 7.46, 0.2)
    a = tr.finish()
    fade = int(2.5 * SR)
    a[-fade:] *= np.linspace(1, 0, fade)[:, None]
    return level(a)


def write(path, a):
    import wave
    with wave.open(path, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(a, -1, 1) * 32767).astype('<i2').tobytes())


if __name__ == '__main__':
    if sys.argv[1] == 'card2':
        a = card2()
        write(sys.argv[2], a)
        print(sys.argv[2], f'{len(a) / SR:.1f} s')
    if sys.argv[1] == 'card3':
        a = card3()
        write(sys.argv[2], a)
        print(sys.argv[2], f'{len(a) / SR:.1f} s')
    if sys.argv[1] == 'card4':
        a = card4()
        write(sys.argv[2], a)
        print(sys.argv[2], f'{len(a) / SR:.1f} s')
    if sys.argv[1] == 'card5':
        a = card5()
        write(sys.argv[2], a)
        print(sys.argv[2], f'{len(a) / SR:.1f} s')
    if sys.argv[1] == 'card6':
        a = card6()
        write(sys.argv[2], a)
        print(sys.argv[2], f'{len(a) / SR:.1f} s')
    if sys.argv[1] == 'card7':
        a = card7()
        write(sys.argv[2], a)
        print(sys.argv[2], f'{len(a) / SR:.1f} s')
