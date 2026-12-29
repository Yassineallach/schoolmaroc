"""The sound of act 1 in charcoal: the voice, the film's own music, and what is seen (fire, chalk, earth, wind)."""
import os, subprocess, wave, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); O = HERE + '/../oni'; SR = 48000; END = 40.96; N = int(END * SR); A = {1: .8, 2: 7.15, 3: 11.83, 4: 20.61, 5: 26.51, 6: 31.64}
def rd(f, a=0, t=99): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), '-t', str(t), '-i', f, '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).reshape(-1, 2)
v = np.zeros((N, 2)); m = np.zeros((N, 2)); s = np.zeros(N); rng = np.random.default_rng(4)
for f, at in A.items(): a = rd(f'{O}/audio/{f}.wav'); i = int(at * SR); a = a[:N - i]; v[i:i + len(a)] += a
b = rd(f'{O}/out/score/bed.wav', 4.15, END); m[:len(b)] += b; env = np.convolve(np.abs(v).mean(1), np.ones(9600) / 9600, 'same'); m *= (1 - .45 * np.clip(env / .03, 0, 1))[:, None]
def put(x, at, g): i = max(0, int(at * SR)); x = x[:N - i]; s[i:i + len(x)] += x * g
def band(d, lo, hi): n = int(d * SR); x = np.fft.rfft(rng.standard_normal(n)); f = np.fft.rfftfreq(n, 1 / SR); x[(f < lo) | (f > hi)] = 0; x = np.fft.irfft(x, n); return x / np.abs(x).max()
def drum(at, g, f=52): u = np.arange(int(1.2 * SR)) / SR; put(np.sin(2 * np.pi * (f * u + 2 * (1 - np.exp(-u * 22)))) * np.exp(-u * 5.2), at, g)
def hiss(at, d, g, lo, hi): x = band(d, lo, hi); put(x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** .6, at, g)
def chalk(a, b, n, g, d=.12):
    for t in np.sort(rng.uniform(a, b, n)): x = band(d * rng.uniform(.6, 1.4), 2200, 8500); put(x * np.linspace(0, 1, len(x)) ** .4 * np.linspace(1, 0, len(x)), t, g * rng.uniform(.5, 1))
def fire(a, b, g):
    x = band(b - a, 90, 700); k = np.minimum(1, np.minimum(np.linspace(0, b - a, len(x)) / .5, np.linspace(b - a, 0, len(x)) / .4)); put(x * k, a, g * .5)
    for t in rng.uniform(a, b - .1, int(11 * (b - a))): put(rng.standard_normal(300) * np.exp(-np.arange(300) / rng.uniform(15, 60)), t, g * rng.uniform(.15, .8))
def at(c, t): return A[c] + t
for t in (7.0, 16.0, 20.3, 26.2, 31.35, 36.55): hiss(t - .05, .6, .035, 1200, 7000)                    # chalk wipes from one picture to the next
fire(0, 7.0, .035); hiss(0, .9, .03, 200, 2000); drum(at(1, 3.2), .34, 44); chalk(at(1, 3.95), at(1, 4.95), 11, .04); drum(at(1, 5.8), .40)
drum(at(2, 1.1), .28, 46); hiss(at(2, 3.28), .9, .05, 300, 3000)
for t in (at(3, 3.62), at(3, 3.9), at(3, 7.1)): hiss(t - .05, .5, .035, 1500, 8000)
drum(at(3, 4.7), .30, 60); drum(at(3, 5.65), .32, 60); drum(at(3, 7.5), .30, 46)
for i, t in enumerate((.35, .82, 1.32, 1.62, 1.90)): drum(at(4, t), .20, 74 - 5 * i)
for t in (3.0, 3.95, 4.55): hiss(at(4, t), .6, .035, 1500, 8000)
fire(26.3, 31.5, .05)
for t in (2.70, 3.22, 3.90): hiss(at(5, t) - .05, .7, .045, 250, 2200)
x = band(3.2, 30, 260); put(x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** .8, at(6, .85), .16)                                                   # the earth gives way
for t in rng.uniform(at(6, 1.0), at(6, 4.6), 46): x = band(rng.uniform(.04, .12), 120, 1400); put(x * np.linspace(1, 0, len(x)) ** 2, t, rng.uniform(.02, .07))
for t in (1.1, 1.35, 1.75): x = band(.05, 300, 3500); put(x * np.linspace(1, 0, len(x)) ** 3, at(6, t), .10)
drum(at(6, 1.46), .42, 46); x = band(4.9, 180, 900); put(x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** 1.2, 36.6, .035)                          # wind over the dead rice
hiss(at(6, 6.75), .7, .07, 250, 2500); drum(at(6, 7.2), .42, 42)
if os.environ.get('STEMS'): np.savez(f'{HERE}/out/act1_stems.npz', v=v.astype(np.float32), s=s.astype(np.float32)); raise SystemExit
r = lambda q: float(np.sqrt((q ** 2).mean())); print('voice', round(r(v), 3), 'noises', round(r(s), 3)); x = np.tanh(v + m + s[:, None]); k = int(1.1 * SR); x[-k:] *= np.linspace(1, 0, k)[:, None] ** 1.3
w = wave.open(f'{HERE}/out/act1.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x.clip(-.95, .95) * 32767).astype('<i2').tobytes()); w.close(); print('peak', round(float(np.abs(x).max()), 2), 'last word ends', round(A[6] + 8.12, 2))
subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", f"{HERE}/out/act1.wav", "-af", "volume=5.2dB,alimiter=limit=0.76:level=false:attack=4:release=80", "-ar", "48000", "-c:a", "pcm_s16le", f"{HERE}/out/loud.wav"], check=True)   # as loud as the published film
