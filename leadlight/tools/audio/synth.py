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
for i, f in enumerate([523.25, 659.25, 783.99, 1046.5, 1318.5]):
    place(solve, glass(f, 2.4) * (.9 - .1 * i), i * .085)
save("solve", solve, .6)
bridge = np.zeros(int(3.2 * SR))
for i in range(9):
    x = t(.3)
    place(bridge, (lowpass(noise(.3), 420) * np.exp(-x * 22) * 3 + np.sin(2 * np.pi * (110 + 9 * i) * x) * np.exp(-x * 16)), i * .15)
for i, f in enumerate([392, 523.25, 659.25]):
    place(bridge, glass(f, 1.5) * .5, 1.4 + i * .12)
save("bridge", bridge, .5)


# Music: a slow piano figure over soft strings, 24 bars, built to loop.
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
                "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1", str(out / "music.ogg")], input=raw, check=True)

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
