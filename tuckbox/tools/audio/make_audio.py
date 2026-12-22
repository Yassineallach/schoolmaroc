"""Synthesises every sound in Tuckbox. Run: python3 tools/audio/make_audio.py
Needs numpy and ffmpeg. Output goes to assets/audio."""
import pathlib
import subprocess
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


# (bars of chords, melody pool, seconds a chord, brightness)
MOODS = {
    "calm": ([[43, 55, 59, 62, 69], [40, 52, 59, 62, 66], [48, 55, 60, 64, 71], [50, 57, 62, 66, 69]] * 2, [67, 69, 71, 74, 76, 78, 81], 8.0, 900),
    "warm": ([[41, 53, 57, 60, 67], [46, 53, 58, 62, 69], [38, 50, 57, 60, 65], [48, 55, 58, 64, 67]] * 2, [65, 67, 69, 72, 74, 77, 79], 7.0, 1100),
    "strange": ([[40, 52, 59, 64, 66], [41, 53, 60, 64, 71], [43, 50, 59, 62, 69], [37, 52, 56, 64, 71]] * 2, [64, 66, 71, 72, 76, 78, 83], 9.0, 700),
}


def music(name):
    chords, pool, bar, cut = MOODS[name]
    n = int(SR * bar * len(chords))
    dry = np.zeros((2, n))

    def add(at, y, pan):
        idx = (int(at * SR) + np.arange(len(y))) % n  # tails wrap, so the loop has no seam
        dry[0, idx] += y * np.cos(pan * np.pi / 2)
        dry[1, idx] += y * np.sin(pan * np.pi / 2)

    for i, chord in enumerate(chords):
        x = t(bar * 1.6)
        swell = np.sin(np.pi * np.clip(x / (bar * 1.6), 0, 1)) ** 1.4
        for j, m in enumerate(chord):
            pad = sum(np.sin(2 * np.pi * hz(m) * (1 + d) * x + rng.uniform(0, 6)) + 0.3 * np.sin(4 * np.pi * hz(m) * (1 + d) * x) for d in (-0.0016, 0.0013))
            add(i * bar - bar * 0.3, lowpass(pad * swell, cut) * (0.055 if j else 0.09), 0.25 + 0.5 * j / 4)
        last = None
        for beat in np.arange(0, 8):
            if rng.random() < (0.62 if beat % 2 == 0 else 0.3):
                m = int(rng.choice([p for p in pool if p != last and min(abs((p - c) % 12) for c in chord) in (0, 2, 5)] or pool))
                last = m
                add(i * bar + beat * bar / 8 + rng.uniform(0, 0.03), felt(m, 4.5, rng.uniform(0.35, 0.7)) * 0.16, rng.uniform(0.3, 0.7))
        if name == "strange":
            add(i * bar + bar * 0.5, mallet(int(rng.choice(pool)) + 12, 1.5, 0.3) * 0.05, rng.uniform(0.1, 0.9))

    tail = t(3.2)
    wet = []
    for ch in range(2):
        ir = lowpass(rng.standard_normal(len(tail)), 3200) * np.exp(-tail * 1.9)
        ir /= np.sqrt((ir ** 2).sum())
        wet.append(np.fft.irfft(np.fft.rfft(dry[ch]) * np.fft.rfft(ir, n), n))
    y = dry + 0.55 * np.array(wet)
    y = y / np.abs(y).max() * 0.7
    raw = (y.T * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", str(OUT / f"music_{name}.ogg")], input=raw, check=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    effects()
    for mood in MOODS:
        music(mood)
