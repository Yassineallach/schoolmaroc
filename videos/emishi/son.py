"""The sound of an act: the voice untouched, the pen and what is seen, and a quiet score on the instruments of the oni film."""
import os, sys, wave, subprocess, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE + '/../oni_fusain', HERE + '/../oni']
from film_sound import Track, rd, SR
import film_score as FS
class Son(Track):
    def pen(s, a, b, g=.05, n=None):
        """A steel point cutting its lines: quick dry scratches, closer together at first."""
        for t in a + (b - a) * np.sort(s.rng.uniform(0, 1, n or int(15 * (b - a)))) ** 1.2:
            d = s.rng.uniform(.05, .17); x = s.band(d, s.rng.uniform(1900, 3200), s.rng.uniform(6000, 9500)); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .7 * (.7 + .3 * np.sin(u * d * 900)), t, g * s.rng.uniform(.35, 1))
    def stamp(s, t, g): s.thud(t, g, 50, 700, .30); s.crack(t + .005, g * .35, 500, 2600, .10); s.hiss(t - .16, .16, g * .10, 300, 1600)
    def hooves(s, a, b, g):
        t = a
        while t < b:
            for d, k in ((0, 1), (.105, .75), (.20, .9)): s.thud(t + d + s.rng.uniform(-.012, .012), g * k * s.rng.uniform(.7, 1) * min(1, (b - t) / .8, .3 + (t - a) / .6), 70, 620, .10)
            t += .44 * s.rng.uniform(.94, 1.06)
    def water(s, a, b, g): x = s.band(b - a, 350, 2600); u = np.arange(len(x)) / SR; k = np.minimum(1, np.minimum(u / .6, (b - a - u) / .9)); s.put(x * k.clip(0) * (.65 + .25 * np.sin(u * 5.1) + .10 * np.sin(u * 13.7)), a, g)
    def mallet(s, t, g, f=380): u = np.arange(int(.16 * SR)) / SR; s.put(np.sin(2 * np.pi * f * u) * np.exp(-u * 46) + .5 * np.sin(2 * np.pi * f * 2.7 * u) * np.exp(-u * 70), t, g); s.crack(t, g * .5, 900, 4200, .03)
    def arrow(s, t, g): s.hiss(t - .24, .25, g * .35, 1500, 6000); s.thud(t, g, 90, 1300, .16); s.mallet(t, g * .55, 250); u = np.arange(int(.5 * SR)) / SR; s.put(np.sin(2 * np.pi * 31 * u) * np.sin(2 * np.pi * 168 * u) * np.exp(-u * 8), t + .01, g * .35)
    def score(s, moods, lead=1.2):
        """moods: [(start, mood)]: each rings over into the next."""
        m = np.zeros((s.N, 2)); at = [t for t, _ in moods] + [s.end]
        for i, (t, k) in enumerate(moods):
            x = FS.section(k, at[i + 1] - t, 40 + i); d = subprocess.run(['ffmpeg', '-v', 'error', '-f', 'f32le', '-ar', str(FS.SR), '-ac', '2', '-i', '-', '-ar', str(SR), '-f', 'f32le', '-'], input=x.astype('<f4').tobytes(), capture_output=True, check=True).stdout; x = np.frombuffer(d, '<f4').reshape(-1, 2); j = int(t * SR); x = x[:s.N - j]; m[j:j + len(x)] += x
        s.m = m
    def write(s, name, music=.235, noises=.38, fade=1.3):
        """Levels approved on the earlier films: music about 16 dB under the voice, noises a little above it, never over a word."""
        v = np.zeros((s.N, 2))
        for f, t in s.A.items(): a = rd(f'{HERE}/audio/{f}.wav'); i = int(round(t * SR)); a = a[:s.N - i]; v[i:i + len(a)] += a
        e = np.convolve(np.abs(v).mean(1), np.ones(9600) / 9600, 'same'); duck = (1 - .42 * np.clip(e / .03, 0, 1))[:, None]; m = s.m * duck * music; n = noises * s.s[:, None] * (1 - .30 * np.clip(e / .03, 0, 1))[:, None]; k = int(fade * SR); tail = np.ones(s.N); tail[-k:] = np.linspace(1, 0, k) ** 1.3; r = lambda q: 20 * np.log10(np.sqrt((q ** 2).mean()) + 1e-9); print(name, 'voice %.1f dB, music %.1f, noises %.1f' % (r(v), r(m), r(n)))
        raw = f'{HERE}/out/{name}_raw.wav'; w = wave.open(raw, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(((np.tanh(v + m + n) * tail[:, None]).clip(-.95, .95) * 32767).astype('<i2').tobytes()); w.close()
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-i', raw, '-af', 'volume=7.4dB,alimiter=limit=0.76:level=false:attack=4:release=80', '-ar', '48000', '-c:a', 'pcm_s16le', f'{HERE}/out/{name}.wav'], check=True); os.remove(raw)
