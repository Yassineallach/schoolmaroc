"""The sound of the three samples: the voice, the film's music bed, and each craft's own noises."""
import os, subprocess, wave, numpy as np
O = os.environ.get('PRINTS_FILM', '/home/user/schoolmaroc/videos/oni'); OUT = os.environ.get('PRINTS_OUT', '/tmp/prints'); os.makedirs(OUT, exist_ok=True)      # a film with audio/N.wav and out/score/bed.wav
SR = 48000; END = 16.2; N = int(END * SR); C2, C3 = .9, 6.1
def rd(f, a=0, t=99): return np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-ss', str(a), '-t', str(t), '-i', f, '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, np.float32).reshape(-1, 2)
v = np.zeros((N, 2)); m = np.zeros((N, 2))
for f, at in ((2, C2), (3, C3)): a = rd(f'{O}/audio/{f}.wav'); i = int(at * SR); a = a[:N - i]; v[i:i + len(a)] += a
b = rd(f'{O}/out/score/bed.wav', 10.4, END); m[:len(b)] += b * 1.0; env = np.convolve(np.abs(v).mean(1), np.ones(9600) / 9600, 'same'); m *= (1 - .45 * np.clip(env / .03, 0, 1))[:, None]
for st in ('bois', 'fusain', 'gravure'):
    s = np.zeros(N); rng = np.random.default_rng(4)
    def put(x, at, g): i = int(at * SR); x = x[:N - i]; s[i:i + len(x)] += x * g
    def band(d, lo, hi): n = int(d * SR); x = np.fft.rfft(rng.standard_normal(n)); f = np.fft.rfftfreq(n, 1 / SR); x[(f < lo) | (f > hi)] = 0; x = np.fft.irfft(x, n); return x / np.abs(x).max()
    def drum(at, g, f=62): u = np.arange(int(1.1 * SR)) / SR; put(np.sin(2 * np.pi * (f * u + 2 * (1 - np.exp(-u * 22)))) * np.exp(-u * 5.5), at, g)
    def hiss(at, d, g, lo, hi): x = band(d, lo, hi); put(x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** .6, at, g)
    def scrapes(a, b, n, g, lo, hi, d=.11):
        for t in np.sort(rng.uniform(a, b, n)): k = d * rng.uniform(.6, 1.4); x = band(k, lo, hi); put(x * np.linspace(0, 1, len(x)) ** .4 * np.linspace(1, 0, len(x)), t, g * rng.uniform(.5, 1))
    M, HO, R, B, CO, D, RE, OG = C2 + 1.34, C2 + 4.2, C3 + 3.62, C3 + 3.9, C3 + 4.72, C3 + 5.68, C3 + 7.3, C3 + 8.28
    if st == 'bois':
        drum(.05, .3); scrapes(.5, 3.2, 26, .045, 900, 5200); scrapes(M - .5, M + .9, 16, .05, 700, 4200); scrapes(HO - .3, HO + .3, 7, .05, 1100, 6000)
        for t in (R, B, RE): drum(t, .30, 80); hiss(t, .30, .03, 300, 2500)
        scrapes(CO - .05, CO + .4, 5, .07, 1000, 6000); scrapes(D - .05, D + .25, 4, .07, 1000, 6000)
    elif st == 'fusain':
        drum(.75, .22, 48); scrapes(.5, 3.2, 20, .022, 2500, 9000, .22); drum(M, .4); hiss(HO - .05, .8, .06, 300, 3000); u = np.arange(int(.05 * SR)) / SR
        for t in rng.uniform(HO, END - .5, 90): put(rng.standard_normal(240) * np.exp(-np.arange(240) / 40), t, .012 * rng.uniform(.3, 1))
        for t in (R, B, RE): hiss(t - .05, .5, .035, 1500, 8000)
        drum(CO, .28); drum(D, .3)
    else:
        scrapes(.5, 3.4, 40, .018, 3500, 10000, .13); scrapes(M - .5, M + .9, 20, .02, 3500, 10000, .13); scrapes(HO - .3, HO + .3, 8, .02, 3500, 10000)
        for t in (R, B, RE): hiss(t - .05, .7, .03, 500, 2600)
        scrapes(CO, CO + .4, 5, .03, 3000, 9000); scrapes(D, D + .25, 4, .03, 3000, 9000)
    drum(OG, .35); x = np.tanh(v + m + s[:, None]); x[-21600:] *= np.linspace(1, 0, 21600)[:, None]
    w = wave.open(f'{OUT}/p_{st}.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x.clip(-.95, .95) * 32767).astype('<i2').tobytes()); w.close(); print(st, round(float(np.abs(x).max()), 2))
