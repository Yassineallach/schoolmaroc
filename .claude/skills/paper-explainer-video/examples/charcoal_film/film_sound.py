"""Sound tools shared by acts 2-4 and the ending: the voice, the film's own music (its place in the whole bed), and what is seen."""
import os, subprocess, wave, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); O = HERE + '/../oni'; SR = 48000
def rd(f, a=0, t=999): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), '-t', str(t), '-i', f, '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).reshape(-1, 2)
class Track:
    def __init__(s, A, end, bed_at, seed=4): s.A, s.end, s.N, s.bed, s.rng = A, end, int(end * SR), bed_at, np.random.default_rng(seed); s.s = np.zeros(s.N)
    def at(s, c, t): return s.A[c] + t
    def put(s, x, t, g): i = max(0, int(t * SR)); x = x[:max(0, s.N - i)]; s.s[i:i + len(x)] += x * g
    def band(s, d, lo, hi): n = int(d * SR); x = np.fft.rfft(s.rng.standard_normal(n)); f = np.fft.rfftfreq(n, 1 / SR); x[(f < lo) | (f > hi)] = 0; x = np.fft.irfft(x, n); return x / np.abs(x).max()
    def drum(s, t, g, f=52): u = np.arange(int(1.2 * SR)) / SR; s.put(np.sin(2 * np.pi * (f * u + 2 * (1 - np.exp(-u * 22)))) * np.exp(-u * 5.2), t, g)
    def hiss(s, t, d, g, lo, hi): x = s.band(d, lo, hi); s.put(x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** .6, t, g)
    def wind(s, a, b, g, lo=180, hi=900): x = s.band(b - a, lo, hi); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .7 * (.7 + .3 * np.sin(u * (b - a) * 1.7)), a, g)
    def chalk(s, a, b, n, g, d=.12):
        for t in np.sort(s.rng.uniform(a, b, n)): x = s.band(d * s.rng.uniform(.6, 1.4), 2200, 8500); s.put(x * np.linspace(0, 1, len(x)) ** .4 * np.linspace(1, 0, len(x)), t, g * s.rng.uniform(.5, 1))
    def brush(s, a, b, g): x = s.band(b - a, 500, 3800); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .5 * (.6 + .4 * np.sin(u * 14)), a, g)
    def fire(s, a, b, g):
        x = s.band(b - a, 90, 700); k = np.minimum(1, np.minimum(np.linspace(0, b - a, len(x)) / .5, np.linspace(b - a, 0, len(x)) / .4)); s.put(x * k, a, g * .5)
        for t in s.rng.uniform(a, b - .1, int(11 * (b - a))): s.put(s.rng.standard_normal(300) * np.exp(-np.arange(300) / s.rng.uniform(15, 60)), t, g * s.rng.uniform(.15, .8))
    def thud(s, t, g, lo=60, hi=900, d=.35): x = s.band(d, lo, hi); s.put(x * np.exp(-np.linspace(0, 7, len(x))), t, g); s.drum(t, g * .9, 48)
    def metal(s, t, g, f=410): u = np.arange(int(1.6 * SR)) / SR; s.put(sum(np.sin(2 * np.pi * f * r * u) * np.exp(-u * (2.4 + 1.5 * i)) / (1 + i) for i, r in enumerate((1, 2.41, 3.87, 5.19))) * .5, t, g)
    def crack(s, t, g, lo=700, hi=5000, d=.09): x = s.band(d, lo, hi); s.put(x * np.exp(-np.linspace(0, 6, len(x))), t, g)
    def write(s, name, fade=1.1):
        v, m = np.zeros((s.N, 2)), np.zeros((s.N, 2))
        for f, t in s.A.items(): a = rd(f'{O}/audio/{f}.wav'); i = int(round(t * SR)); a = a[:s.N - i]; v[i:i + len(a)] += a
        if os.environ.get('STEMS'): np.savez(f'{HERE}/out/{name}_stems.npz', v=v.astype(np.float32), s=s.s.astype(np.float32)); return
        b = rd(f'{O}/out/score/bed.wav', s.bed, s.end); m[:len(b)] += b[:s.N]; env = np.convolve(np.abs(v).mean(1), np.ones(9600) / 9600, 'same'); m *= (1 - .45 * np.clip(env / .03, 0, 1))[:, None]
        x = np.tanh(v + m + s.s[:, None]); k = int(fade * SR); x[-k:] *= np.linspace(1, 0, k)[:, None] ** 1.3; raw = f'{HERE}/out/{name}_raw.wav'
        w = wave.open(raw, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x.clip(-.95, .95) * 32767).astype('<i2').tobytes()); w.close()
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', raw, '-af', 'volume=5.2dB,alimiter=limit=0.76:level=false:attack=4:release=80', '-ar', '48000', '-c:a', 'pcm_s16le', f'{HERE}/out/{name}.wav'], check=True); os.remove(raw)      # as loud as the published film
        r = lambda q: float(np.sqrt((q ** 2).mean())); print(name, 'voice rms', round(r(v), 3), 'music', round(r(m), 3), 'noises', round(r(s.s), 3))
