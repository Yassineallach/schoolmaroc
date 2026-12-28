import subprocess, wave
from line import *
SR = 48000; N = int(END * SR); rng = np.random.default_rng(4)
def rd(f, a=0, t=99): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), '-t', str(t), '-i', f, '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).reshape(-1, 2)
v = np.zeros((N, 2)); m = np.zeros((N, 2)); s = np.zeros(N)
for f, at in ((1, A1), (2, A2), (3, A3)): a = rd(f'{ONI}/audio/{f}.wav'); i = int(at * SR); a = a[:N - i]; v[i:i + len(a)] += a
b = rd(f'{ONI}/out/score/bed.wav', 4.6, END); m[:len(b)] += b * 1.0
env = np.convolve(np.abs(v).mean(1), np.ones(9600) / 9600, 'same'); m *= (1 - .45 * np.clip(env / .03, 0, 1))[:, None]
def put(x, at, g): i = int(at * SR); x = x[:N - i]; s[i:i + len(x)] += x * g
def clap(at, g=.16, f=1250): u = np.arange(int(.25 * SR)) / SR; put((np.sin(2 * np.pi * f * u) + .6 * np.sin(2 * np.pi * f * 1.51 * u) + .3 * np.sin(2 * np.pi * f * 2.3 * u)) * np.exp(-u * 48), at, g)
def taiko(at, g=.4, f=62): u = np.arange(int(1.1 * SR)) / SR; put(np.sin(2 * np.pi * (f * u + 5 * (1 - np.exp(-u * 22)) / 22 * 9)) * np.exp(-u * 5.5) + .15 * rng.standard_normal(len(u)) * np.exp(-u * 60), at, g)
def brush(a, b, g=.018): n = int((b - a) * SR); x = np.fft.rfft(rng.standard_normal(n)); f = np.fft.rfftfreq(n, 1 / SR); x[(f < 1800) | (f > 7000)] = 0; x = np.fft.irfft(x, n); x /= np.abs(x).max(); put(x * np.sin(np.pi * np.linspace(0, 1, n)) ** .4 * (.7 + .3 * np.sin(np.linspace(0, 40 * (b - a), n))), a, g)
brush(.15, 3.0); brush(3.05, 4.7); brush(9.75, 11.2); taiko(JAPON - .5, .22); clap(2.6, .10); taiko(L_ONI + 1.0, .3); clap(DEMON, .12); taiko(MASSIVE, .5); clap(HOMME, .07, 1900)
for t0 in (ROUGE, BLEUE): clap(t0, .08, 900)
clap(CORNES, .15); clap(CORNES + .09, .11, 1400); taiko(CORNES, .25); taiko(DENTS, .4); clap(DENTS, .13)
for t0 in (A3 + 6.54, A3 + 6.90): clap(t0, .16, 780)
taiko(OGRE2 - .1, .4)
x = np.tanh(v + m + s[:, None]); x[-14400:] *= np.linspace(1, 0, 14400)[:, None]; w = wave.open(f'{OUT}/line.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x.clip(-.95, .95) * 32767).astype('<i2').tobytes()); print(np.abs(x).max())
