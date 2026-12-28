"""Voice, the film's own score and a few sounds made here: out/sound.wav"""
import subprocess, wave
import numpy as np
from common import *
SR = 48000; N = int(END * SR); rng = np.random.default_rng(4)
def rd(f, ss=0, t=99): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(ss), '-t', str(t), '-i', f, '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).reshape(-1, 2)
v = np.zeros((N, 2)); m = np.zeros((N, 2)); s = np.zeros(N)
for f, at in (('37', .4), ('38', 6.52)):
    a = rd(f'{ONI}/audio/{f}.wav'); i = int(at * SR); a = a[:N - i]; v[i:i + len(a)] += a
b = rd(f'{ONI}/out/score/bed.wav', 227.65, END); m[:len(b)] += b * 1.06
env = np.convolve(np.abs(v).mean(1), np.ones(9600) / 9600, 'same'); m *= (1 - .45 * np.clip(env / .03, 0, 1))[:, None]
def band(n, lo, hi):
    x = np.fft.rfft(rng.standard_normal(n)); f = np.fft.rfftfreq(n, 1 / SR); x[(f < lo) | (f > hi)] = 0; x = np.fft.irfft(x, n); return x / np.abs(x).max()
def put(x, at, g): i = int(at * SR); x = x[:N - i]; s[i:i + len(x)] += x * g
n = int(.5 * SR); u = np.arange(n) / SR
put(band(n, 900, 5000) * np.exp(-((u - .22) / .07) ** 2), TRANCHA - .2, .30)                         # the blade in the air
n = int(1.6 * SR); u = np.arange(n) / SR
put(sum(np.sin(2 * np.pi * f * u) * np.exp(-u * d) for f, d in ((2310, 5), (3470, 6), (5120, 8))), TRANCHA + .04, .035)   # steel
put(np.sin(2 * np.pi * (48 * u + 14 * (1 - np.exp(-u * 18)) / 18 * 6)) * np.exp(-u * 5), TRANCHA + .05, .5)
put(np.sin(2 * np.pi * 44 * u) * np.exp(-u * 7), 5.52, .35)                                         # the head falls
def growl(d, f0): u = np.arange(int(d * SR)) / SR; ph = np.cumsum(f0 * (1 + .12 * np.sin(2 * np.pi * 3.1 * u) + .05 * band(len(u), 1, 12))) / SR; return np.tanh(3 * np.sin(2 * np.pi * ph) * (1 + .7 * np.sin(2 * np.pi * 23 * u))) * np.sin(np.pi * np.clip(u / d, 0, 1)) ** .8
put(growl(3.2, 46), PUISSANT - .2, .10); put(growl(1.6, 62), MORDRE - .3, .16)
n = int(.25 * SR); u = np.arange(n) / SR
for t in (11.55, 11.95, 14.22): put(band(n, 300, 2600) * np.exp(-u * 45), t, .28 if t < 14 else .5)       # the jaws
x = v + m + s[:, None]; x = np.tanh(x * 1.0) ; x[-6000:] *= np.linspace(1, 0, 6000)[:, None]
os.makedirs('out', exist_ok=True); w = wave.open('out/sound.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x.clip(-.95, .95) * 32767).astype('<i2').tobytes()); print(np.abs(x).max())
