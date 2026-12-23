"""Plays the tunes in score.py on made-up instruments and writes them as loops.
Run: python3 tools/audio/music.py [name ...]    Needs numpy and ffmpeg."""
import re
import subprocess
import sys
import zlib
from functools import lru_cache

import numpy as np

from make_audio import OUT, SR, highpass, hz, lowpass, t
from score import SCORE

LOUDNESS = -18.0  # LUFS, the same for every tune
LENGTHS = {"": 1.0, "'": 0.5, '"': 0.25, ".": 1.5, "-": 2.0, "--": 3.0, "---": 4.0}


# ---- instruments: note number, length in seconds, strength from 0 to 1 -------------

def partials(f, x, parts):
    """Sum of (ratio, level, decay), leaving out what is too high to hear cleanly."""
    y = np.zeros_like(x)
    for ratio, level, decay in parts:
        if f * ratio < 15000:
            y += level * np.sin(2 * np.pi * f * ratio * x) * np.exp(-x * decay)
    return y


def soft_start(y, x, sec):
    return y * np.minimum(1, x / sec)


def marimba(m, sec, v):
    x, f = t(1.5), hz(m)
    return soft_start(partials(f, x, [(1, 1, 4.5), (3.93, 0.32 * v, 15), (9.2, 0.13 * v, 40), (2, 0.1, 8)]), x, 0.002)


def kalimba(m, sec, v):
    x, f = t(1.9), hz(m)
    return soft_start(partials(f, x, [(1, 1, 3.2), (2, 0.22, 5), (5.4, 0.3 * v, 18), (6.9, 0.12 * v, 28)]), x, 0.0015)


def musicbox(m, sec, v):
    x, f = t(2.6), hz(m)
    return soft_start(partials(f, x, [(1, 0.9, 2.1), (2.01, 0.35, 3), (3.02, 0.22 * v, 5), (5.2, 0.18 * v, 11), (8.1, 0.06 * v, 22)]), x, 0.001)


def glass(m, sec, v):
    x, f = t(sec + 3.0), hz(m)
    y = partials(f, x, [(1, 1, 0.7), (1.003, 0.6, 0.7), (2.0, 0.25, 1.0), (2.76, 0.16 * v, 1.8), (4.1, 0.07, 3)])
    return soft_start(y, x, 0.08)


def felt(m, sec, v):
    x, f = t(min(sec + 1.6, 4.5)), hz(m)
    y = np.zeros_like(x)
    for k in range(1, 9):
        if f * k < 12000:
            for d in (-0.5, 0.5):
                y += 0.55 * v ** (k * 0.35) / k ** 1.45 * np.sin(2 * np.pi * (f * k * (1 + 0.0003 * k * k) + d * 0.4) * x + k) * np.exp(-x * (1.0 + 0.5 * k))
    return soft_start(y, x, 0.008)


def pluck(m, sec, v):
    x, f = t(1.6), hz(m)
    parts = [(k, (0.6 + 0.4 * v) ** k * abs(np.sin(k * 0.62)) / k ** 0.75, 2.6 + 1.5 * k) for k in range(1, 13)]
    return soft_start(partials(f, x, parts), x, 0.0015) * 0.8


def clav(m, sec, v):
    x, f = t(min(sec, 0.6) + 0.12), hz(m)
    parts = [(k, abs(np.sin(k * 0.42)) / k ** 0.55, 4 + 1.1 * k) for k in range(1, 18)]
    return soft_start(partials(f, x, parts), x, 0.001) * ends(x, 0.07) * 0.75


def ends(x, sec):
    """Fades out over the last `sec` seconds."""
    return np.minimum(1, (x[-1] - x) / sec)


def blown(m, sec, v, levels, start):
    x, f = t(sec + 0.12), hz(m)
    wobble = 0.0035 * np.clip((x - 0.25) / 0.4, 0, 1) * np.sin(2 * np.pi * 5.1 * x)
    phase = 2 * np.pi * np.cumsum(f * (1 + wobble)) / SR
    y = sum(level * np.sin(k * phase) for k, level in levels if f * k < 12000)
    return y * np.minimum(1, x / start) * (0.8 + 0.2 * np.exp(-x * 3)) * ends(x, 0.12)


def ocarina(m, sec, v):
    return blown(m, sec, v, [(1, 0.85), (2, 0.16), (3, 0.13 * v), (5, 0.03)], 0.045)


def reed(m, sec, v):
    return blown(m, sec, v, [(1, 0.6), (2, 0.12), (3, 0.36), (4, 0.06), (5, 0.2 * v), (7, 0.1 * v), (9, 0.05 * v)], 0.03)


def bass(m, sec, v):
    """The upper partials are what a phone speaker can play, so there are plenty."""
    x, f = t(sec + 0.1), hz(m)
    y = np.zeros_like(x)
    for k, level in [(1, 0.8), (2, 0.5), (3, 0.42), (4, 0.26), (5, 0.18), (6, 0.12), (7, 0.08)]:
        y += level * np.sin(2 * np.pi * f * k * x) * np.exp(-x * (0.7 + 0.8 * k))
    return soft_start(y, x, 0.006) * ends(x, 0.09)


def pad(m, sec, v):
    x, f = t(sec * 1.35), hz(m)
    y = np.zeros_like(x)
    for d in (-0.0021, 0.0004, 0.0019):
        for k in range(1, 8):
            if f * k < 6000:
                y += np.sin(2 * np.pi * f * k * (1 + d) * x + k * 1.7 + d * 9000) / k ** 1.55 / 3
    return y * np.sin(np.pi * np.clip(x / x[-1], 0, 1)) ** 0.8


def hit(sec, decay, low, high, seed):
    y = np.random.default_rng(seed).standard_normal(int(SR * sec))
    y = highpass(lowpass(y, high), low)
    return y / np.abs(y).max() * np.exp(-t(sec) * decay)


def drop(start, end, sec, decay):
    x = t(sec)
    return np.sin(2 * np.pi * np.cumsum(end + (start - end) * np.exp(-x * 34)) / SR) * np.exp(-x * decay)


def put(*parts):
    y = np.zeros(max(len(p) for p in parts))
    for p in parts:
        y[: len(p)] += p
    return y


DRUMS = {  # sound, level, place between left and right
    "kick": (lambda: put(drop(190, 62, 0.32, 13), 0.16 * hit(0.03, 130, 500, 3500, 1)), 0.62, 0.5),
    "tom": (lambda: put(drop(230, 118, 0.4, 10), 0.1 * hit(0.05, 60, 300, 2000, 2)), 0.42, 0.38),
    "brush": (lambda: put(hit(0.2, 22, 700, 6500, 3), 0.35 * drop(240, 185, 0.1, 40)), 0.26, 0.55),
    "clap": (lambda: put(hit(0.16, 32, 900, 5000, 4), np.concatenate([np.zeros(500), 0.8 * hit(0.12, 40, 900, 5000, 5)])), 0.24, 0.45),
    "shaker": (lambda: hit(0.07, 55, 4200, 11000, 6), 0.1, 0.68),
    "hat": (lambda: hit(0.05, 95, 5500, 13000, 7), 0.1, 0.62),
    "tick": (lambda: put(drop(1900, 1500, 0.05, 110), 0.3 * hit(0.02, 200, 2000, 8000, 8)), 0.12, 0.3),
    "block": (lambda: put(drop(900, 820, 0.1, 55), 0.5 * drop(1420, 1390, 0.07, 80)), 0.22, 0.35),
}
PLAYERS = dict(marimba=(marimba, 0.36), kalimba=(kalimba, 0.33), musicbox=(musicbox, 0.27), glass=(glass, 0.2), felt=(felt, 0.36),
               pluck=(pluck, 0.3), clav=(clav, 0.26), ocarina=(ocarina, 0.2), reed=(reed, 0.17), bass=(bass, 0.34), pad=(pad, 0.062))


@lru_cache(maxsize=4000)
def note(player, m, sec, v):
    make, level = PLAYERS[player]
    return (make(m, sec, v) * level * (0.45 + 0.55 * v)).astype(np.float32)


@lru_cache(maxsize=None)
def drum(name):
    return DRUMS[name][0]().astype(np.float32)


# ---- reading the score -----------------------------------------------------------

def read_tune(text, beats):
    """[(start in beats, step, length)] for four bars."""
    out = []
    for b, bar in enumerate(text.split("|")):
        at = 0.0
        for word in bar.split():
            step, length = re.fullmatch(r"(-?\d+|r)(\D*)", word).groups()
            if step != "r":
                out.append((b * beats + at, int(step), LENGTHS[length]))
            at += LENGTHS[length]
        assert abs(at - beats) < 1e-6, f"bar {b + 1} of '{text}' has {at} beats"
    return out


class Tune:
    def __init__(self, name):
        self.name, s = name, SCORE[name]
        self.s, self.beats, self.beat = s, s.get("beats", 4), 60 / s["bpm"]
        self.rng = np.random.default_rng(zlib.crc32(name.encode()))
        self.form = s["form"].split()
        self.bar = self.beats * self.beat
        self.n = int(round(SR * self.bar * 8 * len(self.form)))
        self.dry, self.wet, self.echo = (np.zeros((2, self.n), np.float32) for _ in range(3))
        self.chords = [[int(c) for c in line.split()] for line in s["chords"]]
        self.tunes = [read_tune(line, self.beats) for line in s["tune"]]

    def pitch(self, step):
        octave, i = divmod(step, 7)
        return self.s["key"] + 12 * octave + self.s["scale"][i]

    def add(self, sec, y, pan=0.5, wet=0.3, echo=0.0):
        """Notes that run past the end come round to the beginning, so the loop has no seam."""
        start = int(sec * SR) % self.n
        first = min(len(y), self.n - start)
        for ch, gain in ((0, np.cos(pan * np.pi / 2)), (1, np.sin(pan * np.pi / 2))):
            for bus, level in ((self.dry, 1.0), (self.wet, wet), (self.echo, echo)):
                if level:
                    bus[ch, start : start + first] += y[:first] * (gain * level)
                    if first < len(y):
                        bus[ch, : len(y) - first] += y[first:] * (gain * level)

    def when(self, bar, at):
        """Seconds from bar and beat, with swing and a slightly unsteady hand."""
        swing = self.s.get("swing", 0)
        half = at * 2
        if swing and abs(half - round(half)) < 1e-6 and round(half) % 2 == 1:
            at += swing
        return max(0.0, bar * self.bar + at * self.beat + self.rng.normal(0, 0.004))

    def play(self, player, step, bar, at, length, v, **where):
        v = float(np.clip(round(v + self.rng.normal(0, 0.05), 1), 0.2, 1.0))
        self.add(self.when(bar, at), note(player, self.pitch(step), round(length * self.beat, 3), v), **where)

    def near(self, step, chord):
        """The note of the chord closest to a step."""
        tones = [chord + i + 7 * o for i in (0, 2, 4) for o in range(-3, 4)]
        return min(tones, key=lambda n: (abs(n - step), n))

    def melody(self, which, bar, change=False):
        """Four bars of tune. Long and leading notes settle on the chord. The second time round
        it is told a little differently."""
        out = []
        for at, step, length in self.tunes[which]:
            b = int(at // self.beats)
            beat = at - b * self.beats
            chord = self.chords[which][b]
            if length >= 1 or beat == 0:
                step = self.near(step, chord)
            if change and length == 1 and self.rng.random() < 0.3:
                out += [(b, beat, step, 0.5), (b, beat + 0.5, step + int(self.rng.choice([-1, 1])), 0.5)]
            else:
                out.append((b, beat, step, length))
        return [(bar + b, beat, step, length) for b, beat, step, length in out]

    # ---- the parts ------------------------------------------------------------

    def part(self, first, letters, order):
        which = 1 if letters[0] == "B" else 0
        letters = letters.lstrip("B")
        chords = self.chords[which]
        lift = 0.1 if "d" in letters else 0.0
        for i in range(8):
            bar, chord = first + i, chords[i % 4]
            if "p" in letters:
                for j, step in enumerate((0, 4, 7, 9, 13) if i % 2 else (0, 4, 7, 9, 11)):
                    step = self.voice(chord + step, -7, 5)
                    self.add(bar * self.bar - 0.12 * self.bar, note("pad", self.pitch(step), round(self.bar, 3), 0.7), pan=0.15 + 0.17 * j, wet=0.5)
            if "b" in letters:
                self.bass(bar, chord, chords[(i + 1) % 4], i, "d" in letters)
            if "a" in letters:
                self.arpeggio(bar, chord, "m" in letters)
            self.drums(bar, i, letters)
        if "m" in letters:
            for half in range(2):
                self.tell(self.melody(which, first + 4 * half, half == 1), half, "h" in letters, 0.72 + lift, first + 4 * half, which)
        if self.s["idea"] in ("falling", "rising", "both"):
            self.endless(first)

    def voice(self, step, low, high):
        while step > high:
            step -= 7
        while step < low:
            step += 7
        return step

    def bass(self, bar, chord, following, i, busy):
        root = self.voice(chord, -16, -10) if self.s["key"] >= 62 else self.voice(chord, -13, -7)
        whole = self.beats
        if self.s["idea"] == "swallow":
            for at, step, length in ((0, 0, 0.7), (1.5, 0, 0.3), (2, 4, 0.4), (2.5, 7, 0.4), (3.5, 6, 0.4)):
                self.play("bass", root + step, bar, at, length, 0.8, wet=0.08)
        elif not self.s["drums"]:
            self.play("bass", root, bar, 0, whole * 0.95, 0.5, wet=0.3)
        elif whole == 3:
            self.play("bass", root, bar, 0, 1.8, 0.75, wet=0.12)
        elif busy:
            for at, step, length in ((0, 0, 0.9), (whole * 0.375, 0, 0.4), (whole * 0.5, 4, 0.9)):
                self.play("bass", root + step, bar, at, length, 0.78, wet=0.08)
            if i % 2:
                self.play("bass", self.voice(following - 1, -16, -9), bar, whole - 0.5, 0.45, 0.6, wet=0.08)
        else:
            self.play("bass", root, bar, 0, whole * 0.5, 0.7, wet=0.12)
            self.play("bass", root + 4, bar, whole * 0.5, whole * 0.4, 0.55, wet=0.12)

    def arpeggio(self, bar, chord, under):
        steps = [int(x) for x in self.s["arpeggio"].split()]
        base = self.voice(chord, -4, 2)
        gap = self.beats / len(steps)
        for i, step in enumerate(steps):
            if self.rng.random() < 0.07:
                continue
            self.play(self.s["arp"], base + step, bar, i * gap, gap * 1.6, (0.42 if under else 0.55) + (0.12 if i == 0 else 0),
                      pan=0.32 + 0.4 * (i % 2), wet=0.32, echo=0.22)

    def drums(self, bar, i, letters):
        if "d" not in letters and "s" not in letters:
            return
        for name, line in self.s["drums"].items():
            if "d" not in letters and name in ("kick", "brush", "clap", "tom"):
                continue
            level, pan = DRUMS[name][1:]
            for k, c in enumerate(line):
                extra = i == 7 and name in ("block", "tick", "tom") and k >= len(line) - 4 and self.rng.random() < 0.6
                if c == "x" or extra:
                    accent = 1.0 if k % 4 == 0 else 0.7
                    self.add(self.when(bar, k * self.beats / len(line)), drum(name) * (level * accent * self.rng.uniform(0.85, 1.05)), pan=pan, wet=0.14)

    # ---- how the tune is told ----------------------------------------------------

    def tell(self, tune, half, second, v, first, which):
        idea, lead, other = self.s["idea"], self.s["lead"], self.s["second"]
        up = self.s.get("up", 0)
        say = lambda who, notes, v, pan: [
            self.play(who, step + up, bar, at, length * 0.94, v, pan=pan, wet=0.34, echo=0.16) for bar, at, step, length in notes]
        if idea == "doors":  # left and right take turns, like neighbours
            for i, n in enumerate(tune):
                say(lead if i % 2 == 0 else other, [n], v, 0.16 if i % 2 == 0 else 0.84)
            return
        if idea == "handover":  # each two bars someone else has the tune
            for n in tune:
                who = [lead, other, "ocarina", self.s["arp"]][((n[0] - first) // 2 + half * 2) % 4]
                say(who, [n], v, 0.42)
        elif idea == "swallow":  # each time round, the end of the tune is gone
            keep = tune[: max(3, int(len(tune) * (1.0 if half == 0 else 0.7)))]
            say(lead, keep, v, 0.45)
            if len(keep) < len(tune):
                bar, at, step, _ = tune[len(keep)]
                for k in range(4):
                    self.play("marimba", step + up - 2 * k, bar, at + k * 0.25, 0.2, 0.7 - 0.1 * k, pan=0.5, wet=0.3)
        elif idea == "scraps":  # bits of the other worlds' tunes, in this one's key
            source = list(SCORE)[1 + (first // 4) % 15]
            borrowed = Tune.__new__(Tune)
            borrowed.__dict__.update(self.__dict__)
            borrowed.tunes = [read_tune(SCORE[source]["tune"][0], SCORE[source].get("beats", 4))]
            bars = [n for n in borrowed.tunes[0] if n[0] < 2 * self.beats]
            chords = self.chords[which]
            say(lead, [(first + int(a // self.beats), a % self.beats, self.near(s, chords[int(a // self.beats) % 4]) if l >= 1 else s, l) for a, s, l in bars], v, 0.38)
            say(other, [n for n in tune if n[0] - first >= 2], v * 0.9, 0.62)
            return
        elif idea == "twins":  # two play as one, left and right
            say(lead, tune, v, 0.15)
            say(other, tune, v * 0.85, 0.85)
        elif idea == "lost":  # the tune goes missing, a note at a time
            for i, (bar, at, step, length) in enumerate(tune):
                if half == 0 or i < 2 or self.rng.random() > i / len(tune):
                    far = i / len(tune) * (0.4 + 0.6 * half)
                    self.play(lead, step + up, bar, at, length * 0.94, v * (1 - 0.45 * far), pan=0.45 + 0.4 * far, wet=0.34 + 0.6 * far, echo=0.16 + 0.3 * far)
        elif idea == "tiny":  # short notes, each with a smaller one after it
            for bar, at, step, length in tune:
                self.play(lead, step + up, bar, at, 0.3, v, pan=0.42, wet=0.3, echo=0.2)
                if length >= 1:
                    self.play(other, step + up + 7, bar, at + 0.5, 0.2, v * 0.5, pan=0.75, wet=0.4)
        elif idea == "trade":  # halfway through, the two change places: the one that led now follows
            def leads(n):
                return ((n[0] - first) // 2 + half) % 2 == 0
            for n in tune:
                say(lead if leads(n) else other, [n], v, 0.25 if leads(n) else 0.75)
                if second and n[3] >= 1:
                    chord = self.chords[which][(n[0] - first) % 4]
                    say(other if leads(n) else lead, [(n[0], n[1], self.near(n[2] - 2, chord), n[3])], v * 0.6, 0.75 if leads(n) else 0.25)
            return
        elif idea == "spill":  # nothing holds it in: the end of each bar runs over into the next
            for i, n in enumerate(tune):
                last = i + 1 == len(tune) or tune[i + 1][0] != n[0]
                if n[1] == 0 and n[0] > first:  # and the next one is in before its bar begins
                    n = (n[0] - 1, self.beats - 0.5, n[2], n[3] + 0.5)
                say(lead, [n], v, 0.42)
                if last:
                    for k in range(3):
                        self.play(other, n[2] + up - 2 * k + 4, n[0] + 1, k * 0.5 + 0.5, 0.45, v * (0.6 - 0.14 * k), pan=0.7, wet=0.38)
            return
        elif idea == "aside":  # comes in at the middle, then slips out at one side, off the beat
            say(lead, tune, v, 0.5)
            for i, (bar, at, step, length) in enumerate(tune):
                if i % 3 == 2 and at + 0.75 < self.beats:
                    side = 1 if i % 2 else -1
                    for k in range(3):
                        self.play(other, step + up + k + 1, bar, at + 0.25 + k * 0.25, 0.22, v * (0.7 - 0.15 * k), pan=0.5 + side * 0.15 * (k + 1), wet=0.36)
        elif idea == "stubborn":  # stays on its note, and knocks
            say(lead, tune, v, 0.45)
            for bar in {n[0] for n in tune}:
                self.add(self.when(bar, self.beats - 0.5), drum("block") * 0.5, pan=0.7, wet=0.2)
        else:
            say(lead, tune, v, 0.45)
        if not second:
            return
        if idea == "nest":  # the same tune inside itself, half as fast and lower down
            for bar, at, step, length in tune:
                if bar - first < 2:
                    b = (bar - first) * self.beats + at
                    chord = self.chords[which][int(b * 2 // self.beats)]
                    self.play(other, self.near(step, chord) - 7, first, b * 2, length * 1.9, v * 0.85, pan=0.66, wet=0.4)
        elif idea == "speeds":  # three at once: half, normal and double speed
            for bar, at, step, length in tune:
                b = (bar - first) * self.beats + at
                for speed, shift, pan in ((2, -7, 0.7), (0.5, 7, 0.25)):
                    for start in ((0,) if speed == 2 else (0, 2 * self.beats)):
                        place = start + b * speed
                        if place < 4 * self.beats:
                            chord = self.chords[which][int(place // self.beats)]
                            self.play(other, self.near(step, chord) + shift, first, place, length * speed, v * 0.6, pan=pan, wet=0.4)
        elif idea == "mirror":  # answered upside down, from the other side
            for bar, at, step, length in tune:
                place = (bar - first) * self.beats + at + self.beats / 2
                chord = self.chords[which][int(place // self.beats) % 4]
                self.play(other, self.near(8 - step, chord), first, place, length * 0.94, v * 0.7, pan=0.85, wet=0.4)
        elif idea == "back":  # answered by the same tune from its end to its start
            for bar, at, step, length in tune:
                place = 4 * self.beats - (bar - first) * self.beats - at - length
                chord = self.chords[which][int(place // self.beats)]
                self.play(other, self.near(step, chord) - 7 + up, first, place, length * 0.94, v * 0.65, pan=0.78, wet=0.4)
        elif idea == "stretch":  # the first half of the tune again, drawn out to twice its length
            for bar, at, step, length in tune:
                place = ((bar - first) * self.beats + at) * 2
                if place < 4 * self.beats:
                    chord = self.chords[which][int(place // self.beats)]
                    self.play(other, self.near(step, chord) + up, first, place, length * 1.9, v * 0.7, pan=0.74, wet=0.4)
        elif idea == "round":  # a second voice comes in one bar later
            for bar, at, step, length in tune:
                chord = self.chords[which][(bar - first + 1) % 4]
                self.play(other, self.near(step, chord) if length >= 1 else step, bar + 1, at, length * 0.94, v * 0.8, pan=0.7, wet=0.34)
        else:  # a third or so below, holding on
            for bar, at, step, length in tune:
                if length >= 1:
                    chord = self.chords[which][(bar - first) % 4]
                    self.play(other, self.near(step - 2, chord), bar, at, length * 0.94, v * 0.62, pan=0.68, wet=0.4)

    def endless(self, first):
        """Glides that seem to go one way for ever: as each fades out at one end another has
        begun at the other. Eight bars bring it round to where it started."""
        length = int((first + 8) * self.bar * SR) - int(first * self.bar * SR)
        x = np.arange(length) / length
        ways = {"falling": [-1], "rising": [1], "both": [1, -1]}[self.s["idea"]]
        for way in ways:
            turned = 0.0  # each picks up exactly where the one before it stops, so nothing clicks
            for k in range(6) if way > 0 else reversed(range(6)):
                place = (k + (x if way > 0 else 1 - x)) / 6
                turns = turned + np.cumsum(hz(self.s["key"] - 24) * 2 ** (place * 6)) / SR
                turned = turns[-1] % 1
                y = np.sin(2 * np.pi * turns) * np.exp(-((place - 0.52) / 0.17) ** 2)
                self.add(first * self.bar, (y * (0.05 / len(ways))).astype(np.float32), pan=0.25 + 0.1 * k, wet=0.6)

    # ---- mixing ----------------------------------------------------------------

    def render(self):
        for i, letters in enumerate(self.form):
            self.part(i * 8, letters, i)
        step = int(self.beat * 0.75 * SR)
        for k, gain in enumerate((0.5, 0.28, 0.15), 1):
            self.dry += np.roll(self.echo[:: 1 if k % 2 == 0 else -1], step * k, axis=1) * gain
            self.wet += np.roll(self.echo, step * k, axis=1) * gain * 0.4
        x = t(2.6 if self.s["drums"] else 4.5)
        rng = np.random.default_rng(3)
        for ch in range(2):
            room = highpass(lowpass(rng.standard_normal(len(x)), 5200), 180) * np.exp(-x * (2.6 if self.s["drums"] else 1.4))
            room /= np.sqrt((room ** 2).sum())
            self.dry[ch] += np.fft.irfft(np.fft.rfft(self.wet[ch]) * np.fft.rfft(room, self.n), self.n) * 0.8
        # Take the boom out of the bottom, then round off the peaks.
        f = np.fft.rfftfreq(self.n, 1 / SR)
        tilt = 1 / np.sqrt(1 + (55 / np.maximum(f, 1)) ** 4) * (1 + 0.35 / (1 + (2200 / np.maximum(f, 1)) ** 2))
        left, right = (np.fft.rfft(self.dry[ch]) * tilt for ch in range(2))
        # A phone speaker plays little under 400 Hz, so lift what is above until it is half of the whole.
        power = np.abs(left) ** 2 + np.abs(right) ** 2
        shelf = 1 / (1 + (420 / np.maximum(f, 1)) ** 3)
        gain = next((g for g in np.arange(0, 2.1, 0.1) if share_above(400, f, power * (1 + g * shelf) ** 2) > 0.45), 2.0)
        left, right = left * (1 + gain * shelf), right * (1 + gain * shelf)
        # Wider above the bass, for headphones.
        middle, side = (left + right) / 2, (left - right) / 2 * (1 + 0.9 / (1 + (250 / np.maximum(f, 1)) ** 4))
        return np.stack([np.fft.irfft(middle + side, self.n), np.fft.irfft(middle - side, self.n)])


def share_above(cut, f, power):
    return power[f >= cut].sum() / power.sum()


def loudness(raw):
    said = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", "ebur128", "-f", "null", "-"],
                          input=raw, capture_output=True).stderr.decode()
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", said)[-1])


def write(name):
    tune = Tune(name)
    y = tune.render()
    y /= np.sqrt((y ** 2).mean()) * 8
    for _ in range(3):  # rounding the peaks changes the loudness a little, so go round again
        y = np.tanh(y * 10 ** ((LOUDNESS - loudness(y.T.astype("<f4").tobytes())) / 20) * 1.02) / 1.02
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "1",
                    str(OUT / f"music_{name}.ogg")], input=y.T.astype("<f4").tobytes(), check=True)
    print(f"{name:12s} {tune.n / SR:5.0f} s  peak {np.abs(y).max():.2f}", flush=True)


if __name__ == "__main__":
    for name in sys.argv[1:] or SCORE:
        write(name)
