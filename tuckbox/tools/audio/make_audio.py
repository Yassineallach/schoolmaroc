"""Synthesises the sound effects of Boxwards (the music is in music.py). Run: python3 tools/audio/make_audio.py
Needs numpy. Output goes to assets/audio."""
import pathlib
import wave

import numpy as np

SR = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "audio"
rng = np.random.default_rng(7)


def t(sec):
    return np.arange(int(SR * sec)) / SR


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def lowpass(x, cut):
    """Zero-phase gentle low-pass in the frequency domain."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / (1 + (f / cut) ** 4), len(x))


def highpass(x, cut):
    return x - lowpass(x, cut)


def mallet(midi, sec=1.2, bright=1.0):
    """A struck wooden bar: fundamental, the bar's fourth-ish overtone, a knock."""
    x, f = t(sec), hz(midi)
    y = np.sin(2 * np.pi * f * x) * np.exp(-x * 5.5)
    y += 0.28 * bright * np.sin(2 * np.pi * f * 3.93 * x) * np.exp(-x * 17)
    y += 0.10 * bright * np.sin(2 * np.pi * f * 9.2 * x) * np.exp(-x * 45)
    return y * np.minimum(1, x / 0.002)


def felt(midi, sec=4.0, vel=1.0):
    """Soft piano-like tone with slightly spread strings."""
    x, f = t(sec), hz(midi)
    y = np.zeros_like(x)
    for k in range(1, 7):
        a = vel ** (k * 0.5) / k ** 1.9
        for d in (-0.6, 0.6):
            y += a * np.sin(2 * np.pi * (f * k * (1 + 0.0004 * k * k) + d * 0.4) * x + k) * np.exp(-x * (0.9 + 0.55 * k))
    return y * np.minimum(1, x / 0.012) * 0.5


def thump(f0, f1, sec, decay):
    x = t(sec)
    f = f1 + (f0 - f1) * np.exp(-x * 40)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-x * decay)


def noise(sec, cut, decay, low=None):
    y = lowpass(rng.standard_normal(int(SR * sec)), cut)
    if low:
        y = highpass(y, low)
    return y / np.abs(y).max() * np.exp(-t(sec) * decay)


def mix(sec, *parts):
    y = np.zeros(int(SR * sec))
    for at, gain, x in parts:
        i = int(at * SR)
        x = x[: len(y) - i]
        y[i : i + len(x)] += gain * x
    return y


def whoosh(sec, start, end):
    """Noise whose brightness glides from start to end."""
    n = int(SR * sec)
    raw = rng.standard_normal(n)
    out, bands = np.zeros(n), np.geomspace(250, 5000, 9)
    centre = np.geomspace(start, end, n)
    for b in bands:
        band = highpass(lowpass(raw, b * 1.3), b / 1.3)
        out += band / band.std() * np.exp(-((np.log2(centre / b)) ** 2) * 1.6)
    return out / np.abs(out).max() * np.sin(np.pi * np.linspace(0, 1, n)) ** 1.5


def save(name, y, peak):
    y = y * np.minimum(1, np.arange(len(y))[::-1] / (0.01 * SR))
    y = y / np.abs(y).max() * peak
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((y * 32767).astype("<i2").tobytes())


def effects():
    save("step", mix(0.1, (0, 1, thump(420, 260, 0.1, 55)), (0, 0.35, noise(0.05, 2500, 110))), 0.5)
    save("push", mix(0.2, (0, 1, thump(210, 118, 0.2, 26)), (0, 0.4, noise(0.12, 1400, 45)), (0.012, 0.3, mallet(55, 0.15))), 0.75)
    save("bump", mix(0.16, (0, 1, thump(130, 78, 0.16, 32)), (0, 0.2, noise(0.06, 600, 60))), 0.7)
    save("tap", mix(0.09, (0, 1, mallet(76, 0.09, 1.4)), (0, 0.3, noise(0.02, 4000, 200))), 0.5)
    save("undo", mix(0.09, (0, 1, thump(620, 900, 0.09, 60)), (0, 0.3, noise(0.02, 5000, 220))), 0.45)
    save("enter", mix(0.55, (0, 0.55, whoosh(0.34, 2600, 420)), (0.05, 0.7, mallet(74, 0.5)), (0.14, 0.7, mallet(67, 0.41))), 0.65)
    save("exit", mix(0.55, (0, 0.55, whoosh(0.34, 420, 2600)), (0.05, 0.7, mallet(67, 0.5)), (0.14, 0.7, mallet(74, 0.41))), 0.65)
    x = t(0.12)
    pop = np.sin(2 * np.pi * np.cumsum(260 + 900 * (x / 0.12) ** 0.6) / SR) * np.exp(-x * 30)
    save("eat", mix(0.4, (0, 0.8, noise(0.07, 3000, 50, 400)), (0.075, 0.6, noise(0.06, 2200, 55, 300)), (0.15, 1, pop)), 0.8)
    save("cover", mix(0.8, (0, 1, mallet(79, 0.8)), (0.07, 0.6, mallet(86, 0.7))), 0.55)
    tune = [(0, 67), (0.11, 71), (0.22, 74), (0.33, 79), (0.5, 86), (0.5, 74)]
    save("solve", mix(2.0, *[(a, 0.8, mallet(m, 1.4)) for a, m in tune], *[(a, 0.35, felt(m - 12, 1.5)) for a, m in tune]), 0.75)
    shimmer = [(0.05 * i, 0.5 * np.exp(-i * 0.06), mallet(60 + [0, 7, 14, 19, 24, 26, 31, 36][i % 8] + (i // 8), 1.6, 0.6)) for i in range(20)]
    save("endless", mix(2.6, (0, 0.5, whoosh(1.3, 300, 4200)), *shimmer), 0.75)
    # A toy set down on a shelf, for an achievement: two knocks, then three bars that end on the home note.
    save("shelf", mix(1.6, (0, 0.8, thump(260, 150, 0.2, 30)), (0.09, 0.4, thump(330, 190, 0.15, 40)),
                      (0.16, 0.7, mallet(76, 1.2)), (0.27, 0.7, mallet(74, 1.2)), (0.40, 0.9, mallet(79, 1.2)), (0.40, 0.3, felt(67, 1.2))), 0.65)


def takes():
    """Other takes of what is heard all the time, a little different in pitch and weight each."""
    for i, (hi, lo, air) in enumerate([(400, 245, 2200), (440, 275, 2900), (410, 265, 1900)]):
        save(f"step_{i + 2}", mix(0.1, (0, 1, thump(hi, lo, 0.1, 52 + 4 * i)), (0, 0.32, noise(0.05, air, 105 + 10 * i))), 0.5)
    for i, (hi, lo, bar) in enumerate([(200, 112, 54), (218, 124, 57)]):
        save(f"push_{i + 2}", mix(0.2, (0, 1, thump(hi, lo, 0.2, 25 + 3 * i)), (0, 0.42, noise(0.13, 1300 + 250 * i, 42)), (0.014, 0.28, mallet(bar, 0.15))), 0.75)
    save("bump_2", mix(0.16, (0, 1, thump(122, 74, 0.16, 30)), (0, 0.22, noise(0.06, 700, 55))), 0.7)


def more_effects():
    # The way down of a button. "tap" is the way up.
    save("press", mix(0.05, (0, 1, thump(300, 190, 0.05, 95)), (0, 0.35, noise(0.02, 3000, 220))), 0.4)
    # One bead on a counting frame, for numbers that count up.
    save("tick", mix(0.06, (0, 1, mallet(91, 0.06, 0.8)), (0, 0.25, noise(0.012, 6000, 320))), 0.35)
    # A weight under something big. Always heard together with another effect.
    save("boom", mix(0.5, (0, 1, thump(120, 46, 0.5, 9)), (0, 0.25, noise(0.2, 300, 20))), 0.8)
    # Paint chips thrown into the air: a soft puff, then a few coming down.
    falls = [(0.16 + 0.055 * i + 0.02 * (i % 3), 0.16 * 0.86**i, noise(0.02, 5200, 240, 1500)) for i in range(9)]
    save("puff", mix(0.8, (0, 1, noise(0.22, 2600, 20, 250)), (0, 0.5, thump(240, 120, 0.12, 40)), *falls), 0.5)
    # Light on something polished. Only home notes and fifths, so that it fits every tune.
    twinkle = [(0.05 * i, 0.8 * 0.9**i, mallet(m, 0.9, 0.5)) for i, m in enumerate([79, 86, 91, 98, 103])]
    save("shine", mix(1.2, *twinkle), 0.4)
    # A whole world done: the solving tune with an answer, and a low note to stand on.
    tune = [(0, 67), (0.11, 71), (0.22, 74), (0.33, 79), (0.55, 74), (0.66, 79), (0.77, 83), (0.95, 86), (0.95, 79), (0.95, 74), (1.2, 91)]
    save("world", mix(3.2, *[(a, 0.8, mallet(m, 2.0)) for a, m in tune], *[(a, 0.35, felt(m - 12, 2.2)) for a, m in tune],
                      (0.95, 0.9, felt(43, 2.2)), (0.95, 0.5, thump(110, 49, 0.5, 8))), 0.8)
    # No: two dull bars, going down. Not a buzzer.
    save("nope", mix(0.42, (0, 0.9, mallet(62, 0.3, 0.3)), (0.13, 1, mallet(57, 0.29, 0.3)), (0, 0.5, thump(150, 96, 0.14, 32)), (0.13, 0.5, thump(130, 82, 0.16, 30))), 0.5)
    # A lock that holds, and a lock that opens.
    save("locked", mix(0.22, (0, 0.8, mallet(81, 0.06, 2.2)), (0.055, 0.7, mallet(78, 0.06, 2.2)), (0, 0.8, thump(180, 110, 0.16, 34))), 0.45)
    save("open", mix(0.7, (0, 0.6, mallet(84, 0.05, 2.4)), (0.06, 0.8, thump(260, 420, 0.1, 40)), (0.1, 0.8, mallet(74, 0.6)), (0.19, 0.8, mallet(79, 0.5))), 0.5)
    # Starting over: everything slides home.
    save("rewind", mix(0.4, (0, 1, whoosh(0.34, 3600, 380)), *[(0.045 * i, 0.5, thump(760 - 70 * i, 980 - 90 * i, 0.06, 70)) for i in range(6)]), 0.45)
    # The menu comes and goes.
    save("sheet", mix(0.24, (0, 0.8, whoosh(0.2, 700, 2400)), (0.13, 0.5, thump(240, 150, 0.1, 45))), 0.35)
    save("sheet_away", mix(0.2, (0, 0.8, whoosh(0.18, 2200, 600))), 0.3)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    effects()
    takes()  # after the others, so that the noise in those stays as it was
    more_effects()
