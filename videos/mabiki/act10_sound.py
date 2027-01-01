"""The sound of the ending, and the channel's own chime under the end screen."""
from film_sound import *
A, t = {}, 0.
for k in range(88, 92): A[k] = t; w = wave.open(f'{O}/audio/{k}.wav'); t += w.getnframes() / w.getframerate()
s = Track(A, 41.7, None); at = s.at
s.wind(0, 6.0, .025, 260, 1400)
for q in s.rng.uniform(1.6, 5.6, 7):
    for j in range(3): n = int(.07 * SR); v = np.arange(n) / SR; s.put(np.sin(2 * np.pi * (3200 * v + 5000 * v ** 2)) * np.sin(np.pi * np.arange(n) / n) ** 2, q + j * .11, .010)
for o in (5.85, at(89, 0) - .35, at(89, 4.95), at(89, 8.95), at(90, 0) - .35): s.hiss(o - .05, .6, .035, 1200, 7000)
s.hiss(6.0, 1.9, .030, 500, 3200); s.fire(6.0, 10.0, .016); s.chalk(at(89, .42), at(89, 1.1), 7, .04); s.chalk(at(89, 1.12), at(89, 1.8), 7, .04); s.chalk(at(89, 1.88), at(89, 2.6), 7, .04); s.metal(at(89, 1.12), .07, 1040); s.metal(at(89, 1.34), .04, 1040)
s.wind(at(89, 4.9), at(89, 9.1), .022, 260, 1500)
for i in range(24): s.crack(at(90, .15) + 4.5 * (i / 23) ** .62, .035, 1800, 7000, .05)
s.chalk(at(91, -.1), at(91, 1.1), 14, .04); s.s *= .65
e = rd(os.path.join(HERE, '../../.claude/skills/paper-explainer-video/brand/sting_short.wav')).mean(1) * .44; i = int(31.9 * SR); s.s[i:i + len(e)] += e[:s.N - i]; s.write('act10')
