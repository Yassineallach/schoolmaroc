"""The sound of act 7: the voice, the act's music (score.py), and what is seen (brush, coins, rain, water, knife, abacus, doors)."""
from film_sound import *
import act7 as a7
A, END = a7.A, a7.END; s = Track(A, END, HERE + '/out/score/act7.wav', 53); at = s.at
for c in a7.SC[1:]: s.hiss(c.on - .05, .55, .026, 1200, 7000)                                                             # chalk wipes
def water(t0, t1, g): s.wind(t0, t1, g, 260, 1500); s.wind(t0, t1, g * .35, 1500, 5200)
def rub(t, d, g, lo=140, hi=1300): x = s.band(d, lo, hi); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .7 * (.7 + .3 * np.sin(u * 40)), t, g)
# 58: the brush fills the pages, the glass slides on the paper, the marks gather
s.fire(0, at(59, 0), .014)
for i in range(18): rub(at(58, .95 + 3.6 * i / 18), .17, .020, 700, 5200)
rub(at(58, 2.6), 1.6, .018, 200, 1200); rub(at(58, 4.9), 1.2, .034, 900, 6500); s.drum(at(58, 5.5), .24, 44); rub(at(58, 4.95), 1.3, .014, 200, 1100)
# 59: the string swings, then coin after coin
s.fire(at(59, 0), at(60, 0), .010)
for q in (.35, 1.05, 1.6): s.metal(at(59, q), .008, 1568)
for i in range(13): s.metal(at(59, 2.52 + .05 * i), .016 - .0005 * i, (1397, 1661, 1865, 2093)[i % 4]); s.crack(at(59, 2.52 + .05 * i), .022, 1800, 7000, .03)
s.drum(at(59, 2.62), .18, 48)
# 60: rain on the straw, then the light goes out
t0, t1 = at(60, -.1), at(61, 0); s.wind(t0, t1, .030, 900, 7000); s.wind(t0, t1, .020, 300, 1100); rr = np.random.default_rng(60)
for q in np.arange(t0 + .2, t1 - .2, .11): s.crack(q + rr.uniform(0, .1), rr.uniform(.006, .018), 900, 3600, .03)
s.hiss(at(60, 5.16), .35, .022, 800, 4200); s.drum(at(60, 5.25), .44, 38)
# 61: the thread of water, and what it takes away
water(at(61, 0), at(62, 0), .036)
for q in np.arange(.2, 7., .19): s.metal(at(61, q + rr.uniform(-.06, .06)), rr.uniform(.001, .004), rr.uniform(900, 2100))
s.wind(at(61, 1.3), at(61, 5.2), .030, 50, 240); s.drum(at(61, 1.55), .34, 38); s.drum(at(61, 4.0), .24, 40); water(at(61, 5.5), at(62, 0), .030); s.metal(at(61, 6.4), .014, 1175)
# 62: one notch, then another
s.fire(at(62, 0), at(63, 0), .016)
for i, q in enumerate([.55 + 4.35 * (i / 24) ** .60 for i in range(25)]): g = .085 if i < 6 else .060; s.crack(at(62, q), g, 320, 2400, .05); s.drum(at(62, q), .11 if i < 6 else .07, 92)
s.metal(at(62, 1.15), .012, 1661); s.metal(at(62, 3.9), .010, 1661)
# 63: the cold wind on dead rice, then a hand rubs the picture out
s.wind(at(63, 0), at(64, -.2), .036, 220, 1300); s.wind(at(63, 1.5), at(63, 6), .018, 1400, 5600)
for i in range(6): rub(at(63, 7.15 + .2 * i), .24, .050, 500, 5200)
# 64: silk, and the beads of the abacus
s.fire(at(64, 0), at(65, 0), .018); s.metal(at(64, 2.5), .012, 1047); rub(at(64, 3.2), 1.3, .012, 1200, 6000)
for i in range(11): s.crack(at(64, 5.95 + .125 * i), .070, 900, 4200, .035); s.drum(at(64, 5.95 + .125 * i), .05, 130)
# 65, 66: the night, one person after another, then six doors
s.wind(at(65, 0), END, .012, 200, 1100)
for q, f in zip((.45, .80, 2.15, 2.6, 3.05, 3.5), (392, 440, 523, 587, 659, 784)): s.metal(at(65, q), .013, f)
s.wind(at(65, 4.9), at(65, 7.0), .028, 300, 2400)
for i in range(6): rub(at(66, .22 + .285 * i), .42, .036, 700, 5200); s.metal(at(66, .30 + .285 * i), .009, (392, 440, 523, 587, 659, 784)[i])
s.fire(at(66, .5), END, .014); s.drum(at(66, 2.3), .46, 40); s.metal(at(66, 2.3), .020, 392); s.metal(at(66, 2.34), .014, 587)
s.s *= .72; s.write('act7')
