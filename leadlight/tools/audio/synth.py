"""Synthesises every sound in the game. Needs numpy and ffmpeg.

Usage: python3 synth.py <assets/audio>
"""
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

SR = 44100
rng = np.random.default_rng(7)
out = Path(sys.argv[1])


def t(sec):
    return np.arange(int(sec * SR)) / SR


def lowpass(x, hz):
    """One-pole low-pass applied in the frequency domain."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (f / hz) ** 4), len(x))


def highpass(x, hz):
    return x - lowpass(x, hz)


def noise(sec):
    return rng.standard_normal(int(sec * SR))


def glass(freq, sec, bright=1.0):
    """A struck glass: inharmonic partials, the high ones dying first."""
    x = t(sec)
    y = np.zeros_like(x)
    for ratio, amp, decay in [(1, 1, 3.2), (2.32, .5, 5), (4.25, .28 * bright, 9), (6.63, .14 * bright, 14), (9.38, .07 * bright, 22)]:
        if freq * ratio < SR / 2.2:
            y += amp * np.sin(2 * np.pi * freq * ratio * x + rng.uniform(0, 6)) * np.exp(-x * decay)
    return y * np.minimum(1, x / 0.002)


def save(name, y, peak):
    y = y / np.max(np.abs(y)) * peak
    fade = min(len(y), int(0.01 * SR))
    y[-fade:] *= np.linspace(1, 0, fade)
    with wave.open(str(out / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((y * 32767).astype("<i2").tobytes())


def place(buf, y, at):
    i = int(at * SR)
    n = min(len(y), len(buf) - i)
    buf[i:i + n] += y[:n]


x = t(.12)
save("cut", highpass(noise(.12), 2500) * np.exp(-x * 55) * .5 + glass(1900, .12, .6) * np.exp(-x * 30) * .5, .5)
x = t(.2)
save("join", lowpass(noise(.2), 1400) * np.sin(np.pi * x / .2) ** 2, .32)
x = t(.26)
brush = highpass(lowpass(noise(.26), 3200), 500)
save("paint", brush * np.sin(np.pi * np.minimum(1, x / .26) ** .6) * (1 + .4 * np.sin(2 * np.pi * 23 * x)), .3)
x = t(.09)
save("note", highpass(noise(.09), 1200) * np.exp(-x * 45), .25)
x = t(.07)
save("tap", np.sin(2 * np.pi * 520 * x) * np.exp(-x * 70) + .3 * lowpass(noise(.07), 2000) * np.exp(-x * 90), .3)
x = t(.2)
save("deny", (np.sin(2 * np.pi * 170 * x) + .5 * np.sin(2 * np.pi * 181 * x)) * np.exp(-x * 18), .35)
x = t(.1)
save("step", lowpass(noise(.1), 700) * np.exp(-x * 45), .16)

solve = np.zeros(int(3.0 * SR))
# One warm chord in the key of the music. A bell for each piece follows it in the game.
for i, f in enumerate([293.66, 440, 587.33, 739.99, 880]):
    place(solve, glass(f, 2.6, .5) * (.95 - .14 * i), i * .012)
save("solve", solve, .5)
bridge = np.zeros(int(3.2 * SR))
for i in range(9):
    x = t(.3)
    place(bridge, (lowpass(noise(.3), 420) * np.exp(-x * 22) * 3 + np.sin(2 * np.pi * (110 + 9 * i) * x) * np.exp(-x * 16)), i * .15)
for i, f in enumerate([440, 587.33, 739.99]):
    place(bridge, glass(f, 1.5) * .5, 1.4 + i * .12)
save("bridge", bridge, .5)


# Music of the first chapter, the others are in music.py: a slow piano figure over soft strings, 24 bars, built to loop.
BEAT = 60 / 58
BARS = 24
LENGTH = BARS * 4 * BEAT
music = np.zeros((2, int(LENGTH * SR)))


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def wrap(y, at, pan, gain):
    i = int(at * SR)
    idx = (i + np.arange(len(y))) % music.shape[1]
    music[0, idx] += y * gain * np.cos(pan * np.pi / 2)
    music[1, idx] += y * gain * np.sin(pan * np.pi / 2)


def piano(m, sec, vel):
    x = t(sec)
    f = hz(m)
    y = np.zeros_like(x)
    for k in range(1, 9):
        fk = f * k * np.sqrt(1 + .0004 * k * k)
        if fk > 9000:
            break
        y += np.sin(2 * np.pi * fk * x + k) * np.exp(-x * (.55 + .32 * k) * (f / 260) ** .4) * vel ** (.5 * k) / k ** 1.3
    release = np.minimum(1, (sec - x) / .4)
    return y * np.minimum(1, x / .006) * release


def strings(m, sec):
    x = t(sec)
    y = np.zeros_like(x)
    for det in (-.12, 0, .11):
        f = hz(m + det)
        for k in range(1, 6):
            y += np.sin(2 * np.pi * f * k * x + rng.uniform(0, 6)) / k ** 2
    env = np.sin(np.pi * np.clip(x / sec, 0, 1)) ** .7
    return y * env


# D major, moving between its calmer chords. Bass, then upper notes.
CHORDS = {
    "D": (38, [57, 62, 66, 69]), "Bm": (35, [54, 59, 62, 66]), "G": (31, [55, 59, 62, 67]),
    "A": (33, [57, 61, 64, 69]), "Em": (40, [55, 59, 64, 67]), "F#m": (42, [57, 61, 66, 69]),
}
SONG = ["D", "Bm", "G", "A", "D", "F#m", "G", "G", "Em", "A", "D", "Bm",
        "G", "D", "Em", "A", "Bm", "F#m", "G", "D", "Em", "G", "A", "D"]
SCALE = [74, 76, 78, 81, 83, 86]
for bar, name in enumerate(SONG):
    at = bar * 4 * BEAT
    bass, up = CHORDS[name]
    wrap(piano(bass + 12, 6, .55), at, .4, .34)
    for i, step in enumerate([0, 1, 2, 3, 2, 1]):
        if bar % 4 == 3 and i > 3:
            break
        wrap(piano(up[step], 4, .5 + .1 * rng.random()), at + (i + 1) * BEAT * .5 + rng.uniform(0, .02), .45 + .04 * step, .16)
    for m in up[:3]:
        wrap(strings(m, 5.2 * BEAT), at - .6 * BEAT, .3 + .13 * (m % 4), .022)
    if bar % 2 == 0 or rng.random() < .3:
        tones = [n for n in SCALE if (n - bass) % 12 in (0, 2, 3, 4, 7, 9, 10)]
        for k in range(rng.integers(1, 4)):
            wrap(piano(int(rng.choice(tones)), 5, .45), at + (2 + k * .75) * BEAT, .62, .13)

# A soft room: exponentially decaying noise, convolved around the loop.
n = music.shape[1]
for ch in range(2):
    ir = np.zeros(n)
    x = t(2.6)
    ir[:len(x)] = lowpass(rng.standard_normal(len(x)), 3000) * np.exp(-x * 2.4)
    ir /= np.sqrt(np.sum(ir ** 2))
    wet = np.fft.irfft(np.fft.rfft(music[ch]) * np.fft.rfft(ir), n)
    music[ch] = lowpass(music[ch] + .38 * wet, 6000)
music = music / np.max(np.abs(music)) * .7
raw = (music.T * 32767).astype("<i2").tobytes()
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", str(out / "music1.ogg")], input=raw, check=True)

# High air over the islands: a loop of slow gusts, with its end folded into its start.
sec, fold = 24, 4
air = np.zeros(int((sec + fold) * SR))
x = np.arange(len(air)) / SR
for hz_top, period, level in ((260, 11, 1.0), (620, 7, .5), (1500, 5, .16)):
    gust = .62 + .38 * np.sin(2 * np.pi * x / period + rng.uniform(0, 6))
    air += lowpass(rng.standard_normal(len(air)), hz_top) * gust * level * (hz_top / 260) ** -.5
air = highpass(air, 70)
n, m = sec * SR, fold * SR
k = np.sin(np.linspace(0, np.pi / 2, m))
air[:m] = air[:m] * k + air[n:n + m] * k[::-1]
air = air[:n] / np.max(np.abs(air[:n])) * .5
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                "-c:a", "libvorbis", "-q:a", "2", "-map_metadata", "-1", str(out / "air.ogg")],
               input=(air * 32767).astype("<i2").tobytes(), check=True)


# Sounds of the animations, with a generator of their own so that the ones above stay as they are.
rng = np.random.default_rng(11)


def ogg(name, y, peak):
    y = y / np.max(np.abs(y)) * peak
    fade = int(.3 * SR)
    y[-fade:] *= np.linspace(1, 0, fade)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1", str(out / f"{name}.ogg")],
                   input=(y * 32767).astype("<i2").tobytes(), check=True)


# D5. The game shifts it to the note of each piece.
save("bell", lowpass(glass(587.33, 1.5, .35), 5000), .34)

x = t(.18)
save("wrong", lowpass(np.sin(2 * np.pi * 147 * x * (1 - .1 * x)) * np.exp(-x * 24) + .25 * np.sin(2 * np.pi * 392 * x) * np.exp(-x * 60), 900), .26)


def paper(sec, up):
    """Paper sliding over itself: crackle on a breath of noise that opens or closes."""
    x = t(sec)
    k = x / sec if up else 1 - x / sec
    crackle = np.zeros_like(x)
    for at in rng.uniform(0, sec * .9, 34):
        n = int(rng.uniform(.002, .007) * SR)
        i = int(at * SR)
        crackle[i:i + n] += (rng.standard_normal(n) * np.linspace(1, 0, n) * rng.uniform(.3, 1))[:len(x) - i]
    breath = highpass(lowpass(noise(sec)[:len(x)], 5200), 900) * (.35 + .65 * k)
    return (breath * .5 + highpass(crackle, 1400) * .7) * np.sin(np.pi * np.minimum(1, x / sec)) ** .6


save("unroll", paper(.25, True), .22)
save("roll_up", paper(.18, False), .2)

land = np.zeros(int(.5 * SR))
x = t(.08)
place(land, lowpass(noise(.08), 900) * np.exp(-x * 60) * 1.6, 0)
place(land, glass(1174.66, .45, .6) * .6, .012)
place(land, glass(880, .42, .4) * .5, .05)
save("set", land, .36)

# One chord for each stage of a great window: glass over strings, with sparkles that grow in number.
for name, low, high, sparks in (("window1", [50, 57, 62, 66], [74, 78, 81], 5),
                                ("window2", [43, 55, 62, 66, 71], [74, 78, 83, 86], 9),
                                ("window3", [38, 50, 57, 62, 66, 69], [74, 78, 81, 86, 90], 14)):
    y = np.zeros(int(5.0 * SR))
    for m in low:
        s = strings(m, 4.8)
        place(y, s / np.max(np.abs(s)) * .22, 0)
    for i, m in enumerate(high):
        place(y, glass(hz(m), 3.2, .5) * .34, .1 + i * .13)
    for i in range(sparks):
        place(y, glass(hz(rng.choice([86, 90, 93, 98])), .8, .3) * .09, .6 + i * 1.9 / sparks + rng.uniform(0, .06))
    ogg(name, lowpass(y, 7000), .6)

wind = lowpass(noise(3.0), 420) * np.sin(np.pi * t(3.0) / 3.0) ** 1.5 * 6
for i, m in enumerate([62, 69, 74, 78]):
    place(wind, lowpass(glass(hz(m), 1.8, .2), 1800) * .5, .7 + i * .3)
ogg("mist", wind, .42)


# Sounds of the small answers. They too have a generator of their own.
rng = np.random.default_rng(23)

# D6, short and light. The game walks it up the scale as a piece grows and as pieces fit.
x = t(.55)
save("clink", (glass(1174.66, .55, .35) + .22 * glass(587.33, .55, .1)) * np.exp(-x * 5) + .05 * highpass(noise(.55), 5000) * np.exp(-x * 260), .3)

# A seal pressed into wax: a soft blow, and the wax gives.
seal = np.zeros(int(.45 * SR))
x = t(.3)
place(seal, np.sin(2 * np.pi * (74 * x + 9 * (1 - np.exp(-x * 26)))) * np.exp(-x * 17) * 1.3, 0)
place(seal, lowpass(noise(.12), 1300) * np.exp(-t(.12) * 46) * 1.1, 0)
place(seal, highpass(lowpass(noise(.2), 2600), 700) * np.sin(np.pi * t(.2) / .2) ** 2 * .16, .07)
save("seal", seal, .5)

# A pane laid on wood: it touches down twice, and the glass answers.
lay = np.zeros(int(.5 * SR))
for at, level in ((0, 1.0), (.055, .55)):
    x = t(.14)
    place(lay, (lowpass(noise(.14), 620) * np.exp(-x * 42) * 2 + np.sin(2 * np.pi * 132 * x) * np.exp(-x * 34)) * level, at)
place(lay, glass(880, .4, .3) * np.exp(-t(.4) * 9) * .16, .01)
save("lay", lay, .3)

# Hot solder along the seams: a hiss that opens and dies away.
x = t(.95)
hiss = highpass(noise(.95), 3600) * (np.minimum(1, x / .06) * np.exp(-x * 3.4))
hiss *= .7 + .3 * np.clip(lowpass(rng.standard_normal(len(x)), 40) * 9, -1, 1)
for at in rng.uniform(.02, .7, 26):
    n = int(rng.uniform(.002, .005) * SR)
    i = int(at * SR)
    hiss[i:i + n] += rng.standard_normal(n) * np.linspace(1, 0, n) * rng.uniform(.4, 1.3) * np.exp(-at * 2.5)
save("solder", lowpass(hiss, 9000), .16)

# The hero jumps for joy: cloth, and two boots.
leap = np.zeros(int(.8 * SR))
x = t(.22)
place(leap, highpass(lowpass(noise(.22), 1900), 300) * np.sin(np.pi * x / .22) ** 2 * .5, 0)
for at in (.48, .505):
    place(leap, lowpass(noise(.1), 600) * np.exp(-t(.1) * 42) * 1.4, at)
save("leap", leap, .2)

# The bell of the ferry, struck twice, far out in the clouds: a cast bell, whose hum outlasts the strike.
toll = np.zeros(int(6.5 * SR))
for at, loud in ((0, 1), (1.7, .8)):
    x = t(4.6)
    for ratio, amp, decay in [(.5, .55, .7), (1, .8, 1.1), (1.19, .4, 1.6), (1.5, .3, 2.2), (2, .75, 1.9), (2.51, .22, 3.4), (3.01, .2, 4.2), (4.17, .12, 7)]:
        ring = np.sin(2 * np.pi * 293.66 * ratio * x) + .5 * np.sin(2 * np.pi * 293.66 * ratio * 1.003 * x)
        place(toll, ring * np.exp(-x * decay) * np.minimum(1, x / .004) * amp * loud, at)
for back, loud in ((.23, .3), (.41, .22), (.67, .14)):
    place(toll, toll[:int(6 * SR)].copy() * loud, back)
save("ferry", lowpass(toll, 1900) * np.minimum(1, (6.5 - t(6.5)) / 1.2), .42)


# Sounds of the rewards and of the ground, again with a generator of their own.
rng = np.random.default_rng(41)


def fade_out(y, sec):
    n = int(sec * SR)
    y[-n:] *= np.linspace(1, 0, n) ** 1.5
    return y


# The button that leads on: wood, and a glass that answers.
go = np.zeros(int(.5 * SR))
x = t(.09)
place(go, np.sin(2 * np.pi * 390 * x) * np.exp(-x * 62) + .5 * lowpass(noise(.09), 1700) * np.exp(-x * 80), 0)
place(go, lowpass(glass(587.33, .46, .2), 3600) * np.exp(-t(.46) * 7) * .42, .008)
place(go, lowpass(glass(880, .42, .2), 3600) * np.exp(-t(.42) * 8) * .26, .05)
save("go", go, .3)

# A seam that closes: two small blows on lead, and the glass sits tight.
shut = np.zeros(int(.26 * SR))
for at, level in ((0, .6), (.045, 1)):
    x = t(.1)
    place(shut, (np.sin(2 * np.pi * 262 * x) * np.exp(-x * 52) + .7 * highpass(lowpass(noise(.1), 3000), 600) * np.exp(-x * 95)) * level, at)
place(shut, glass(1174.66, .2, .3) * np.exp(-t(.2) * 20) * .22, .047)
save("shut", shut, .26)

# Light that gathers on a piece: many tiny glasses, one after another. The game tunes it to the run.
fit = np.zeros(int(.95 * SR))
for i, m in enumerate([86, 90, 93, 98, 93, 98, 102]):
    place(fit, glass(hz(m), .5, .1) * np.exp(-t(.5) * 7) * (.5 - .045 * i), .03 + i * .047 + rng.uniform(0, .012))
save("fit", lowpass(fit, 7600), .16)

# A hidden pane comes to light: five steps up, and the last one stays.
found = np.zeros(int(2.4 * SR))
for i, m in enumerate([69, 74, 78, 81, 86]):
    place(found, lowpass(glass(hz(m), 1.9 - .2 * i, .4), 6000) * (.5 + .1 * i), i * .085)
for i in range(8):
    place(found, glass(hz(rng.choice([93, 98, 102])), .7, .2) * .1, .5 + i * .12)
save("found", fade_out(found, .8), .4)

# The strip of a window has filled up as far as the next bridge.
gate = np.zeros(int(2.6 * SR))
for m in (50, 57, 62):
    s = strings(m, 2.4)
    place(gate, s / np.max(np.abs(s)) * .2, 0)
for i, m in enumerate([74, 78, 81, 86]):
    place(gate, glass(hz(m), 1.9, .4) * .4, i * .075)
save("gate", fade_out(lowpass(gate, 6500), .7), .42)

# Air that the camera passes on its way down to an altar.
x = t(.62)
k = x / .62
swoop = np.zeros_like(x)
for lo, hi, mid in ((200, 600, .3), (600, 1500, .5), (1500, 3200, .68)):
    swoop += highpass(lowpass(noise(.62), hi), lo) * np.exp(-((k - mid) / .2) ** 2)
save("swoop", swoop * np.sin(np.pi * k) ** .8, .15)


def boot(top, low, body, decay, scrape=0.0, ring=0.0):
    """A boot that comes down: its weight, what it stands on, and what it drags along."""
    x = t(.16)
    y = np.sin(2 * np.pi * body * x * (1 - .8 * x)) * np.exp(-x * 48) * .7
    y += highpass(lowpass(noise(.16), top), low) * np.exp(-x * decay)
    y += scrape * highpass(lowpass(noise(.16), 5200), 1700) * np.exp(-((x - .035) / .028) ** 2)
    y += ring * np.sin(2 * np.pi * body * 2.7 * x) * np.exp(-x * 60)
    return y


# Three of each, so that no two steps in a row are the same.
for kind, loud, made in (("grass", .15, (700, 60, 82, 42, .1)), ("stone", .17, (2400, 250, 128, 74, .05)),
                         ("wood", .2, (900, 90, 158, 50, .0, .55)), ("snow", .15, (1500, 320, 74, 26, .34))):
    for n in range(3):
        low = list(made)
        low[2] *= (1, 1.09, .93)[n]
        low[3] *= (1, .9, 1.12)[n]
        save(f"{kind}{n + 1}", boot(*low), loud)
