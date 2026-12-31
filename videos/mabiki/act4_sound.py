"""The sound of act 4: the voice, the act's music (score.py), and what is seen (doors, hearth, cloth, moths, insects, mist, water, scissors)."""
from film_sound import *
import act4 as a4
A, END = a4.A, a4.END; s = Track(A, END, HERE + '/out/score/act4.wav', 30); at = s.at
for c in a4.SC[1:]: s.hiss(c.on - .05, .55, .026, 1200, 7000)                                                             # chalk wipes
def water(t0, t1, g): s.wind(t0, t1, g, 260, 1500); s.wind(t0, t1, g * .35, 1500, 5200)
def rub(t, d, g, lo=140, hi=1300): x = s.band(d, lo, hi); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .7 * (.7 + .3 * np.sin(u * 40)), t, g)
def wings(t, d, g, f, lo, hi): x = s.band(d, lo, hi); u = np.arange(len(x)) / SR; s.put(x * np.sin(np.pi * u / d) ** .8 * (.5 + .5 * np.sin(2 * np.pi * f * u)), t, g)
s.chalk(.15, 2.3, 26, .030); s.wind(0, at(31, 0), .012, 200, 900)
for q, f in ((2.7, 440), (4.2, 523), (5.6, 587)): s.metal(q, .013, f)
s.fire(at(31, -.1), at(31, 3.9), .032); s.drum(at(31, 2.55), .22, 46); s.chalk(at(31, 2.05), at(31, 3.15), 16, .024)
for w, f in zip(a4.S30b.W, (440, 523, 698)): s.hiss(at(31, w), .30, .034, 500, 4200); s.metal(at(31, w + .05), .020, f); s.drum(at(31, w + .03), .20, 48)
s.fire(at(32, -.1), at(33, 0), .030); rub(at(32, 6.25), .95, .040, 500, 3600); s.metal(at(32, 7.0), .022, 587); s.metal(at(32, 7.25), .016, 880)
for n in range(8): s.metal(at(32, 7.8 + .27 * n), .009, (440, 494, 587, 659, 740, 880, 988, 1175)[n])
s.fire(at(33, 0), at(34, 4.8), .014); s.wind(at(33, 0), at(34, 4.9), .012, 200, 1100)
for q in (2.5, 2.7, 2.95, 3.2, 3.5, 3.9, 4.3): wings(at(34, q), .55, .020, 14, 700, 3600)
s.wind(at(34, 4.9), at(35, 0), .016, 300, 2000)
for k, b, *_ in a4.S34b.FLY: wings(at(34, b), .95, .017, {'dragonfly': 31, 'beetle': 62, 'grasshopper': 44}[k], 300, 2600); s.crack(at(34, b), .020, 200, 1800, .10)
s.wind(at(35, -.1), at(36, 0), .030, 180, 1000); s.chalk(at(35, 4.75), at(35, 6.75), 18, .022); s.wind(at(35, 6.9), at(36, .2), .040, 400, 2600)
water(at(36, -.1), at(37, 0), .020); s.wind(at(36, 6.9), at(37, .1), .030, 500, 3200); s.metal(at(36, 5.65), .018, 523); s.metal(at(36, 7.9), .014, 988)
water(at(37, -.1), at(37, 3.5), .030); s.fire(at(37, 0), at(37, 3.5), .012)
for q in np.arange(.1, 3.3, .19): s.metal(at(37, q + .05 * s.rng.random()), .0065, s.rng.uniform(1100, 2300))              # drops
s.crack(at(37, 4.24), .10, 2500, 9500, .05); s.crack(at(37, 4.33), .13, 3000, 11000, .05); s.metal(at(37, 4.33), .010, 2800); s.hiss(at(37, 5.5), .16, .020, 500, 3000)
s.wind(at(37, 5.3), at(38, 0), .012, 300, 2200); s.metal(at(37, 6.6), .014, 587); s.metal(at(37, 7.5), .013, 740)
s.fire(at(38, 0), END - .5, .018); s.wind(at(38, 1.5), at(38, 3.1), .020, 400, 2400); s.drum(at(38, 2.52), .30, 40); s.wind(at(38, 4.2), END, .022, 250, 1600); s.metal(at(38, 5.1), .014, 392)
s.s *= .72; s.write('act4')
