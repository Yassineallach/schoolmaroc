"""The sound of the ending in charcoal; the end screen keeps the channel's own chime (from the published film's ending)."""
import wave
from film_sound import *
A, t = {}, 0.
for k in range(42, 46): A[k] = t; w = wave.open(f'{O}/audio/{k}.wav'); t += w.getnframes() / w.getframerate()
s = Track(A, 41.7, 262.0); at = s.at
s.wind(0, 6.0, .025, 260, 1400)
for q in s.rng.uniform(1.6, 5.6, 7):
    for j in range(3): n = int(.07 * SR); v = np.arange(n) / SR; s.put(np.sin(2 * np.pi * (3200 * v + 5000 * v ** 2)) * np.sin(np.pi * np.arange(n) / n) ** 2, q + j * .11, .010)
for o in (5.85, at(43, 0) - .35, at(43, 4.95), at(43, 8.95), at(44, 0) - .35): s.hiss(o - .05, .6, .035, 1200, 7000)
s.fire(6.0, 10.0, .035); s.chalk(at(43, .42), at(43, 1.1), 7, .04); s.chalk(at(43, 1.12), at(43, 1.8), 7, .04); s.chalk(at(43, 1.88), at(43, 2.6), 7, .04); s.metal(at(43, 1.12), .07, 1040); s.metal(at(43, 1.34), .04, 1040)
for i in range(24): s.crack(at(44, .15) + 4.5 * (i / 23) ** .62, .035, 1800, 7000, .05)
s.chalk(at(45, -.1), at(45, 1.1), 14, .04)
s.fire(at(43, 5.4), at(43, 8.9), .02); s.drum(at(43, 7.0), .26, 46); s.s *= .65; e = rd(f'{O}/out/final/act5.mp4', 31.7).mean(1) * .55; i = int(31.7 * SR); s.s[i:i + len(e)] += e[:s.N - i]; s.write('act5')
