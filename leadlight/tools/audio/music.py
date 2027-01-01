"""Plays and records the music of the later chapters. Needs numpy and ffmpeg.

Usage: python3 music.py <assets/audio> [2 3 4 5 6]

Every track keeps to the seven notes of D major, so the bells and chords of the game fit all of them.
synth.py makes music1.ogg, the track of the first chapter.
"""
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
LOUDNESS = -16.0  # LUFS, close to music1.ogg
KEY = {2, 4, 6, 7, 9, 11, 1}
NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
CHORDS = {
    "D": (38, [50, 57, 62, 66, 69]), "Em": (40, [52, 59, 64, 67, 71]), "F#m": (42, [54, 61, 66, 69, 73]),
    "G": (43, [55, 59, 62, 67, 71]), "A": (45, [52, 57, 61, 64, 69]), "Bm": (47, [54, 59, 62, 66, 71]),
    "A/G": (43, [55, 61, 64, 69, 73]), "A/C#": (37, [57, 61, 64, 69, 73]),
}


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def midi(name):
    letter, sharp, octave = re.fullmatch(r"([A-G])(#?)(\d)", name).groups()
    m = NOTES[letter] + (sharp == "#") + 12 * (int(octave) + 1)
    assert m % 12 in KEY, name
    return m


def score(text):
    """Notes as "name:beats", with r for a rest. Bars stand between | and must add up."""
    bars = [[(None if n == "r" else midi(n), float(d)) for n, d in (w.split(":") for w in bar.split())] for bar in text.split("|")]
    size = sum(d for _, d in bars[0])
    for i, bar in enumerate(bars):
        assert sum(d for _, d in bar) == size, (i + 1, bar)
    return bars


class Track:
    def __init__(self, bars, beats, bpm, seed):
        # A whole number of blocks keeps the transforms fast. The tempo gives way by a hair.
        self.n = round(bars * beats * 60 / bpm * SR / 4096) * 4096
        self.bar = self.n / SR / bars
        self.beat = self.bar / beats
        self.buf = np.zeros((2, self.n))
        self.rng = np.random.default_rng(seed)

    def t(self, sec):
        return np.arange(int(sec * SR)) / SR

    def lay(self, y, at, pan, gain):
        """What rings past the end goes on at the start, so the loop has no seam."""
        idx = (int(round(at * SR)) + np.arange(len(y))) % self.n
        np.add.at(self.buf[0], idx, y * gain * np.cos(pan * np.pi / 2))
        np.add.at(self.buf[1], idx, y * gain * np.sin(pan * np.pi / 2))

    def late(self):
        return abs(self.rng.normal(0, .009))

    def sing(self, bars, first, voice, pan, gain, up=0, legato=1.06):
        """Plays a melody from the bar "first" on. The first beat of a bar is a little stronger."""
        for b, bar in enumerate(bars):
            beat = 0.0
            for m, d in bar:
                if m is not None:
                    vel = .82 if beat == 0 else .7 + .05 * self.rng.random()
                    self.lay(voice(self, m + up, d * self.beat * legato, vel), (first + b) * self.bar + beat * self.beat + self.late(), pan, gain)
                beat += d


def shape(x, sec, rise, fall):
    return np.clip(x / rise, 0, 1) ** .8 * np.clip((sec - x) / fall, 0, 1) ** 1.2


def string(tr, m, sec, vel, where=.21, bright=1.0, ring=1.0):
    """A plucked string: "where" it is plucked decides which partials are missing."""
    x = tr.t(sec)
    f = hz(m)
    y = np.zeros_like(x)
    for k in range(1, 26):
        fk = f * k * np.sqrt(1 + .00012 * k * k)
        if fk > 9500:
            break
        amp = abs(np.sin(np.pi * k * where)) / k ** (1.75 - .35 * bright * vel)
        y += amp * np.sin(2 * np.pi * fk * x + 1.7 * k) * np.exp(-x * (.7 + .11 * k + .012 * k * k) * (f / 220) ** .55 / ring)
    return y * vel * np.minimum(1, x / .0025) * np.clip((sec - x) / .08, 0, 1)


def harp(tr, m, sec, vel):
    return string(tr, m, max(sec, 3.2), vel, .38, .7, 1.25)


def lute(tr, m, sec, vel):
    """Two strings a hair apart."""
    a = string(tr, m, max(sec, 1.8), vel, .17, 1.15, .75)
    b = string(tr, m + .06, max(sec, 1.8), vel, .15, 1.15, .75)
    return a + .7 * np.roll(b, 180)


def bass(tr, m, sec, vel):
    x = tr.t(sec)
    f = hz(m)
    y = np.sin(2 * np.pi * f * x) + .45 * np.sin(4 * np.pi * f * x) * np.exp(-x * 1.5) + .16 * np.sin(6 * np.pi * f * x) * np.exp(-x * 3)
    return y * vel * np.exp(-x * .55) * shape(x, sec, .02, .35)


def wavering(tr, x, f, depth, rate, after):
    """The phase of a tone whose vibrato sets in late."""
    sway = depth * np.clip((x - after) / .5, 0, 1) * np.sin(2 * np.pi * rate * x + tr.rng.uniform(0, 6))
    return 2 * np.pi * np.cumsum(f * (1 + sway)) / SR


def soft_noise(tr, n, lo, hi):
    f = np.fft.rfftfreq(n, 1 / SR)
    spec = np.fft.rfft(tr.rng.standard_normal(n)) * np.exp(-(np.log(np.maximum(f, 1) / np.sqrt(lo * hi)) / np.log(hi / lo) * 1.6) ** 2)
    y = np.fft.irfft(spec, n)
    return y / np.sqrt(np.mean(y ** 2))


def flute(tr, m, sec, vel, breath=.024, dark=1.0):
    sec += .12
    x = tr.t(sec)
    f = hz(m)
    p = wavering(tr, x, f, .0045, 4.9, .3)
    env = shape(x, sec, .09, .16) * (1 + .06 * np.sin(2 * np.pi * 4.9 * x) * np.clip((x - .3) / .5, 0, 1))
    y = np.sin(p) + .34 / dark * np.sin(2 * p + .4) + .13 / dark ** 2 * np.sin(3 * p) + .04 / dark ** 2 * np.sin(4 * p)
    return (y + breath * soft_noise(tr, len(x), f, f * 4) * (1 + 1.6 * np.exp(-x * 14))) * env * vel


def low_flute(tr, m, sec, vel):
    return flute(tr, m, sec * 1.02, vel, .045, 1.7)


def reed(tr, m, sec, vel):
    """A small concertina: two reeds beating slowly against each other."""
    sec += .08
    x = tr.t(sec)
    y = np.zeros_like(x)
    for cents, amp in ((-3, 1), (4, .8)):
        f = hz(m + cents / 100)
        for k in range(1, 15):
            if f * k > 7000:
                break
            tone = 1 / k ** 1.15 / (1 + (f * k / 1900) ** 2)
            y += amp * tone * (1 if k % 2 else .62) * np.sin(2 * np.pi * f * k * x + .9 * k * k)
    return y * vel * shape(x, sec, .07, .12) * (.88 + .12 * np.sin(np.pi * x / sec))


def thumb(tr, m, sec, vel):
    """A thumb piano: a round tine with a short knock."""
    x = tr.t(2.6)
    f = hz(m)
    y = np.sin(2 * np.pi * f * x) * np.exp(-x * 2.3) + .2 * np.sin(2 * np.pi * f * 2 * x) * np.exp(-x * 4)
    y += .16 * np.sin(2 * np.pi * f * 5.4 * x) * np.exp(-x * 17) + .05 * np.sin(2 * np.pi * f * 9.1 * x) * np.exp(-x * 34)
    return y * vel * np.minimum(1, x / .003)


def celesta(tr, m, sec, vel):
    x = tr.t(3.4)
    f = hz(m)
    y = np.zeros_like(x)
    for ratio, amp, fade in ((1, 1, 1.5), (2.0, .16, 2.4), (3.0, .1, 3.6), (5.42, .09 * vel, 9), (8.9, .03 * vel, 16)):
        if f * ratio < 12000:
            y += amp * np.sin(2 * np.pi * f * ratio * x + ratio) * np.exp(-x * fade)
    return y * vel * np.minimum(1, x / .002)


def rubbed_glass(tr, m, sec, vel):
    """A wet finger on the rim: a slow swell, almost a pure tone."""
    sec += .5
    x = tr.t(sec)
    p = wavering(tr, x, hz(m), .0016, 4.2, .4)
    beat = 1 + .1 * np.sin(2 * np.pi * 3.1 * x + tr.rng.uniform(0, 6))
    return (np.sin(p) + .1 * np.sin(2 * p) + .05 * np.sin(3 * p)) * beat * shape(x, sec, .28, .6) * vel


def strings(tr, m, sec, vel):
    x = tr.t(sec)
    y = np.zeros_like(x)
    for cents in (-9, -3, 4, 10):
        p = wavering(tr, x, hz(m + cents / 100), .002, tr.rng.uniform(4.2, 5.6), .2) + tr.rng.uniform(0, 6)
        for k in range(1, 7):
            y += np.sin(k * p) / k ** 1.9
    return y * .25 * vel * np.sin(np.pi * np.clip(x / sec, 0, 1)) ** .8


def choir(tr, m, sec, vel):
    """Voices on a dark "oo", made by two broad resonances."""
    x = tr.t(sec)
    y = np.zeros_like(x)
    for cents in (-12, -4, 5, 13):
        f = hz(m + cents / 100)
        p = wavering(tr, x, f, .004, tr.rng.uniform(4.4, 5.8), .3) + tr.rng.uniform(0, 6)
        for k in range(1, 12):
            tone = np.exp(-((f * k - 380) / 210) ** 2) + .32 * np.exp(-((f * k - 820) / 260) ** 2) + .02
            y += tone / k ** .5 * np.sin(k * p)
    return y * .3 * vel * np.sin(np.pi * np.clip(x / sec, 0, 1)) ** .9


def piano(tr, m, sec, vel):
    sec = max(sec, 3.5)
    x = tr.t(sec)
    f = hz(m)
    y = np.zeros_like(x)
    for k in range(1, 12):
        fk = f * k * np.sqrt(1 + .0004 * k * k)
        if fk > 9000:
            break
        two = np.exp(-x * (1.4 + .5 * k)) + .6 * np.exp(-x * (.35 + .16 * k))
        y += np.sin(2 * np.pi * fk * x + k) * two * (f / 260) ** -.1 * vel ** (.5 * k) / k ** 1.25
    return y * np.minimum(1, x / .004) * np.clip((sec - x) / .4, 0, 1)


def pad(tr, song, voice, notes, gain, pan=.5, hold=1):
    """Long chords that melt into each other, "hold" bars at a time."""
    for b in range(0, len(song), hold):
        up = CHORDS[song[b]][1]
        for j, i in enumerate(notes):
            tr.lay(voice(tr, up[i % 5] + 12 * (i // 5), (hold + .45) * tr.bar, .8), (b - .22) * tr.bar, pan + .36 * (j / max(1, len(notes) - 1) - .5), gain)


def green_shallows():
    """Noon by the water: a flute over a harp, three beats to the bar. G is home, with a bright C#."""
    a = ["G", "G", "A/G", "A/G", "Em", "Em", "D", "D", "G", "G", "A/G", "A/G", "Bm", "A", "G", "G"]
    b = ["Em", "Em", "A", "A", "D", "D", "Bm", "Bm", "Em", "Em", "F#m", "F#m", "G", "A", "D", "D"]
    song = a + b + a + ["G", "G", "A/G", "A/G", "Em", "D", "G", "G"]
    tr = Track(len(song), 3, 98, 2)
    tune = score("""B4:1 D5:1 E5:1 | F#5:3 | E5:2 C#5:1 | A4:3 | B4:1 E5:1 F#5:1 | G5:2 F#5:1 | F#5:2 E5:1 | D5:3
        | B4:1 D5:1 E5:1 | F#5:2 A5:1 | E5:2 F#5:1 | C#5:3 | D5:1 E5:1 F#5:1 | E5:2 C#5:1 | B4:3 | r:3""")
    middle = score("""G5:2 F#5:1 | E5:3 | A5:2 G5:1 | E5:3 | F#5:1 E5:1 D5:1 | A4:3 | B4:1 D5:1 F#5:1 | E5:1 D5:2
        | G5:2 F#5:1 | E5:1 G5:1 B5:1 | A5:3 | F#5:2 E5:1 | D5:2 B4:1 | C#5:2 E5:1 | D5:3 | r:3""")
    tr.sing(tune, 0, flute, .56, .1)
    tr.sing(middle, 16, flute, .56, .095)
    tr.sing(tune, 32, flute, .56, .1)
    tr.sing(tune, 32, celesta, .3, .05, 12)
    for i, name in enumerate(song):
        low, up = CHORDS[name]
        at = i * tr.bar
        tr.lay(bass(tr, low, tr.bar * 1.1, .7), at, .5, .28)
        order = [0, 2, 3, 4, 3, 2] if i % 2 == 0 else [1, 2, 4, 3, 2, 1]
        for k, step in enumerate(order):
            if i % 8 == 7 and k > 3:
                break
            tr.lay(harp(tr, up[step], 3.2, (.72 if k == 0 else .5) + .08 * tr.rng.random()), at + k * tr.beat / 2 + tr.late(), .3 + .07 * step, .2)
    pad(tr, song, strings, [1, 2, 3], .06, hold=2)
    return tr, 1.7, .26


def old_town():
    """Evening in the lanes: a concertina and a lute in six-eight. E is home, neither glad nor sad."""
    a = ["Em", "D", "Em", "A", "G", "D", "Em", "Em"]
    a2 = ["Em", "D", "Em", "A", "G", "D", "Bm", "Em"]
    b = ["G", "D", "A", "Em", "G", "Bm", "A", "Em"]
    song = ["Em", "D", "Em", "A"] + a + a2 + b + b + a + ["G", "D", "Em", "Em"]
    tr = Track(len(song), 6, 171, 3)
    one = score("""E4:2 F#4:1 G4:2 B4:1 | A4:3 F#4:2 D4:1 | E4:2 G4:1 B4:3 | C#5:2 B4:1 A4:3
        | B4:2 D5:1 B4:2 G4:1 | A4:2 F#4:1 D4:3 | E4:2 F#4:1 G4:2 F#4:1 | E4:6""")
    two = score("""E4:2 F#4:1 G4:2 B4:1 | A4:3 F#4:2 D4:1 | E4:2 G4:1 B4:3 | E5:2 C#5:1 A4:3
        | D5:2 B4:1 G4:3 | F#4:2 A4:1 F#4:3 | D4:2 F#4:1 B4:2 F#4:1 | E4:6""")
    three = score("""B4:2 D5:1 G5:3 | F#5:2 D5:1 A4:3 | C#5:2 E5:1 C#5:3 | B4:6
        | G4:2 B4:1 D5:3 | F#5:2 D5:1 B4:3 | C#5:2 B4:1 A4:3 | B4:6""")
    tr.sing(one, 4, reed, .6, .085)
    tr.sing(two, 12, reed, .6, .085)
    tr.sing(three, 20, reed, .6, .075)
    tr.sing(three, 28, lute, .36, .22)
    tr.sing(three, 28, flute, .64, .032, 12)
    tr.sing(one, 36, reed, .6, .085)
    for i, name in enumerate(song):
        low, up = CHORDS[name]
        at = i * tr.bar
        tr.lay(bass(tr, low, tr.bar * .55, .75), at, .5, .2)
        tr.lay(bass(tr, low + 7 if (low + 7) % 12 in KEY else low, tr.bar * .5, .55), at + 3 * tr.beat, .5, .17)
        steps = [0, 2, 3, 1, 3, 2] if i % 2 == 0 else [0, 2, 4, 1, 3, 2]
        for k, step in enumerate(steps):
            tr.lay(lute(tr, up[step], 1.8, (.66 if k in (0, 3) else .45) + .08 * tr.rng.random()), at + k * tr.beat + tr.late(), .34 + .03 * step, .17)
    pad(tr, song, strings, [1, 2], .055, hold=1)
    return tr, 1.3, .2


def wild_reach():
    """Mist on the fen: a low flute far away over a drone, with a thumb piano. B is home."""
    song = ["Bm", "Bm", "G", "G", "Em", "Em", "F#m", "F#m", "Bm", "Bm", "D", "D", "Em", "Em", "G", "A", "Bm", "Bm", "G", "G", "Em", "F#m", "Bm", "Bm"]
    tr = Track(len(song), 4, 58, 4)
    tune = score("""r:4 | r:3 F#4:1 | r:1 B4:1 D5:2 | C#5:1 B4:3 | r:1 G4:1 B4:2 | A4:1 F#4:3 | A4:2 C#5:2 | F#4:4
        | r:4 | r:2 F#4:1 B4:1 | D5:3 E5:1 | F#5:4 | E5:2 D5:1 B4:1 | G4:4 | B4:2 D5:2 | C#5:3 A4:1
        | B4:4 | r:4 | r:1 D5:1 B4:2 | A4:1 G4:3 | B4:2 G4:2 | A4:3 F#4:1 | B4:4 | r:4""")
    tr.sing(tune, 0, low_flute, .6, .1)
    for i, name in enumerate(song):
        low, up = CHORDS[name]
        at = i * tr.bar
        for k, (when, step) in enumerate([(0, 0), (.75, 2), (1.5, 3), (2.25, 1), (3, 4), (3.5, 2)]):
            if tr.rng.random() < (.12 if k == 0 else .3):
                continue
            tr.lay(thumb(tr, up[step] + (12 if step < 3 else 0), 2, .5 + .25 * tr.rng.random()), at + when * tr.beat + tr.late(), .24 + .1 * step, .17)
        if i % 2 == 0:
            tr.lay(bass(tr, low - 12 if low > 42 else low, tr.bar * 1.7, .8), at, .5, .24)
    pad(tr, song, choir, [0, 1, 2], .09, hold=2)
    pad(tr, song, strings, [0, 3], .06, hold=2)
    wind = soft_noise(tr, tr.n, 260, 900)
    x = np.arange(tr.n) / tr.n * 2 * np.pi
    tr.lay(wind * (.5 + .3 * np.sin(5 * x) + .2 * np.sin(3 * x + 1)), 0, .5, .008)
    return tr, 3.2, .5


def winter_shelf():
    """Clear frost: a celesta over rubbed glass, three slow beats. A is home, and nothing hurries."""
    a = ["A", "A", "G", "G", "D", "D", "A", "A"]
    a2 = ["F#m", "F#m", "G", "G", "Em", "Em", "A", "A"]
    b = ["Bm", "Bm", "G", "G", "D", "D", "A", "A", "Em", "Em", "Bm", "Bm", "G", "A", "D", "D"]
    song = a + a2 + b + a
    tr = Track(len(song), 3, 74, 5)
    tune = score("E5:1 A5:1 B5:1 | C#6:3 | B5:2 A5:1 | D5:3 | F#5:1 A5:1 D6:1 | C#6:2 A5:1 | E5:3 | r:3")
    reply = score("C#5:1 F#5:1 A5:1 | C#6:3 | D6:2 B5:1 | G5:3 | E5:1 G5:1 B5:1 | D6:2 B5:1 | A5:3 | r:3")
    middle = score("""F#5:3 | D6:2 C#6:1 | B5:3 | D6:2 B5:1 | A5:3 | F#5:2 E5:1 | E5:3 | r:3
        | G5:3 | B5:2 A5:1 | F#5:3 | D6:2 F#5:1 | B5:2 G5:1 | C#6:2 E5:1 | D6:3 | r:3""")
    tr.sing(tune, 0, celesta, .58, .2)
    tr.sing(reply, 8, celesta, .58, .2)
    tr.sing(middle, 16, rubbed_glass, .58, .07)
    tr.sing(middle, 16, celesta, .4, .07, 0)
    tr.sing(tune, 32, celesta, .58, .2)
    tr.sing(tune, 32, rubbed_glass, .38, .05, -12)
    for i, name in enumerate(song):
        low, up = CHORDS[name]
        at = i * tr.bar
        tr.lay(harp(tr, low + 12, 4, .6), at + tr.late(), .45, .17)
        for beat, step in ((1, 2), (2, 3)) if i % 2 == 0 else ((1, 3), (2, 4), (2.5, 2)):
            tr.lay(harp(tr, up[step], 3, .4 + .08 * tr.rng.random()), at + beat * tr.beat + tr.late(), .3 + .06 * step, .16)
        if i % 8 == 7:
            for k, m in enumerate((86, 88, 93, 98)):
                tr.lay(celesta(tr, m, 2, .3), at + (.5 + k * .5) * tr.beat + tr.late(), .2 + .2 * k, .05)
    pad(tr, song, rubbed_glass, [1, 2, 3], .035, hold=2)
    pad(tr, song, strings, [0, 2], .055, hold=2)
    return tr, 3.4, .42


def high_glassworks():
    """Dusk before the last window: piano, strings and voices, and a tune that climbs. D is home again."""
    song = ["D", "A/C#", "Bm", "G", "D", "F#m", "G", "A", "Bm", "F#m", "G", "D", "Em", "G", "A", "A",
            "D", "A/C#", "Bm", "F#m", "G", "D", "Em", "A", "D", "G", "D", "D"]
    tr = Track(len(song), 4, 67, 6)
    tune = score("""A4:1 D5:1 E5:1 F#5:1 | E5:3 C#5:1 | D5:1 F#5:1 B5:2 | B5:1 A5:1 G5:2 | A4:1 D5:1 E5:1 F#5:1 | A5:3 F#5:1 | G5:1 F#5:1 D5:2 | E5:4
        | F#5:2 D5:1 F#5:1 | A5:2 F#5:2 | B5:2 A5:1 G5:1 | F#5:4 | G5:2 E5:1 G5:1 | B5:3 D6:1 | C#6:2 A5:2 | E5:4
        | A5:1 D6:1 E6:1 F#6:1 | E6:3 C#6:1 | D6:2 B5:2 | C#6:2 A5:2 | B5:1 D6:1 G5:2 | F#5:2 A5:2 | G5:2 F#5:1 E5:1 | E5:4
        | A4:1 D5:1 E5:1 F#5:1 | D5:4 | r:4 | r:4""")
    tr.sing(tune[:8], 0, piano, .56, .17)
    tr.sing(tune[8:16], 8, rubbed_glass, .6, .085)
    tr.sing(tune[8:16], 8, piano, .5, .08)
    tr.sing(tune[16:24], 16, piano, .56, .17)
    tr.sing(tune[16:24], 16, strings, .4, .1, -12, 1.2)
    tr.sing(tune[16:24], 16, celesta, .66, .05)
    tr.sing(tune[24:], 24, piano, .56, .18)
    for i, name in enumerate(song):
        low, up = CHORDS[name]
        at = i * tr.bar
        tr.lay(piano(tr, low, 5, .6), at, .42, .2)
        if 8 <= i < 24:
            tr.lay(bass(tr, low, tr.bar, .7), at, .5, .24)
        for k, step in enumerate([0, 1, 2, 3, 4, 3, 2, 1]):
            if k == 0 or (i % 4 == 3 and k > 5) or (i >= 26 and k > 4):
                continue
            tr.lay(piano(tr, up[step], 3.5, .42 + .1 * tr.rng.random()), at + k * tr.beat / 2 + tr.late(), .36 + .05 * step, .095)
    loud = [.6] * 8 + [1.0] * 8 + [1.35] * 8 + [.7] * 4
    for b, name in enumerate(song):
        for j, (voice, i) in enumerate(((strings, 0), (strings, 2), (strings, 3), (choir, 1), (choir, 3))):
            if voice is choir and b < 8:
                continue
            tr.lay(voice(tr, CHORDS[name][1][i], 1.45 * tr.bar, .8), (b - .22) * tr.bar, .22 + .14 * j, (.085 if voice is strings else .07) * loud[b])
    return tr, 2.8, .36


def room(tr, sec, wet):
    """A soft room around the loop, brighter at first and darker as it dies."""
    f = np.fft.rfftfreq(tr.n, 1 / SR)
    x = np.arange(int(sec * 1.6 * SR)) / SR
    for ch in range(2):
        ir = np.zeros(tr.n)
        for top, speed in ((5200, 9.5), (2400, 6.9), (900, 5.6)):
            h = np.zeros(tr.n)
            h[:len(x)] = tr.rng.standard_normal(len(x))
            h = np.fft.irfft(np.fft.rfft(h) / np.sqrt(1 + (f / top) ** 4), tr.n)
            ir[:len(x)] += (h[:len(x)] / np.std(h[:len(x)])) * np.exp(-x * speed / sec) * np.minimum(1, x / .012)
        ir /= np.sqrt(np.sum(ir ** 2))
        dry = np.fft.rfft(tr.buf[ch])
        dry[f < 35] = 0
        out = dry * (1 + wet * np.fft.rfft(ir)) / np.sqrt(1 + (f / 8500) ** 4)
        tr.buf[ch] = np.fft.irfft(out, tr.n)
    return tr.buf


def loudness(raw):
    said = subprocess.run(["ffmpeg", "-hide_banner", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", "ebur128", "-f", "null", "-"],
                          input=raw, capture_output=True, check=True).stderr.decode()
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", said)[-1])


def pcm(y):
    return (np.clip(y.T, -1, 1) * 32767).astype("<i2").tobytes()


SONGS = {2: green_shallows, 3: old_town, 4: wild_reach, 5: winter_shelf, 6: high_glassworks}


def main():
    out = Path(sys.argv[1])
    for n in [int(a) for a in sys.argv[2:]] or SONGS:
        tr, sec, wet = SONGS[n]()
        y = room(tr, sec, wet)
        y = y / np.max(np.abs(y)) * .7
        gain = 10 ** ((LOUDNESS - loudness(pcm(y))) / 20)
        y = y * min(gain, .89 / .7)
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", str(out / f"music{n}.ogg")], input=pcm(y), check=True)
        print("music%d %.1f s, %.1f LUFS, peak %.2f" % (n, tr.n / SR, loudness(pcm(y)), np.max(np.abs(y))))


if __name__ == "__main__":
    main()
