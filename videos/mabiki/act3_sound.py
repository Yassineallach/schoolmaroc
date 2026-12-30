"""The sound of act 3: the voice, the act's music (score.py), and what is seen (graves lit, river, embers, drawers, packet)."""
from film_sound import *
import act3 as a3
A, END = a3.A, a3.END; s = Track(A, END, HERE + '/out/score/act3.wav', 24); at = s.at
for c in a3.SC[1:]: s.hiss(c.on - .05, .6, .032, 1200, 7000)                                                              # chalk wipes
def water(t0, t1, g): s.wind(t0, t1, g, 260, 1500); s.wind(t0, t1, g * .35, 1500, 5200)
def rub(t, d, g, lo=140, hi=1300): x = s.band(d, lo, hi); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .7 * (.7 + .3 * np.sin(u * 40)), t, g)
s.wind(0, at(25, 0), .032, 200, 1200)
for i, w in enumerate(a3.S24.T): s.hiss(at(24, w), .28, .040, 500, 4200); s.metal(at(24, w + .06), .014, (294, 330, 349, 440, 466, 587)[i])
s.fire(at(24, .4), at(25, 0), .018); s.drum(at(24, 2.62), .34, 40)
water(at(25, -.1), at(26, 0), .030); s.wind(at(25, 0), at(26, 0), .014, 200, 900); s.drum(at(25, 1.62), .24, 44); s.drum(at(25, 3.84), .34, 38)
for q in (.7, 2.0, 3.3): rub(at(25, q), .5, .020, 500, 2600)                                                              # the water against the straw
water(at(26, -.1), at(27, 0), .026)
for i, q in enumerate((.35, 1.2, 1.95, 2.7, 3.45, 4.2, 5.0)): s.metal(at(26, q), .011, (587, 698, 784, 880, 784, 698, 587)[i])
for q in (6.64, 6.92, 7.2, 7.5, 7.8, 8.1): s.hiss(at(26, q), .22, .022, 700, 4200)                                        # the lights go out
s.drum(at(26, 6.66), .30, 40); s.wind(at(26, 6.4), at(27, 0), .018, 160, 800)
s.fire(at(27, 0), at(28, 0), .030); s.drum(at(27, 1.0), .26, 42)
for q in (.3, 2.6, 4.9, 7.1): s.wind(at(27, q), at(27, q) + 1.5, .010, 300, 1600)                                         # the sleepers breathe
s.metal(at(27, 5.8), .020, 440); s.metal(at(27, 6.6), .018, 587); s.metal(at(27, 7.35), .022, 698)
s.wind(at(28, -.1), at(29, 0), .014, 300, 2400); rub(at(28, 1.0), .6, .030, 700, 3200); s.metal(at(28, 1.62), .024, 660)
for i, (_, _, w) in enumerate(a3.S28.OPEN): rub(at(28, w), .30, .046, 160, 1500); s.thud(at(28, w + .27), .09, 130, 900, .12)
for i in range(11): s.thud(at(28, a3.S28.SHUT + .045 * i + .13), .13, 100, 1100, .12)
s.drum(at(28, 7.68), .30, 42)
for j in range(3): s.metal(at(28, 7.92 + .17 * j), .026, (1175, 1319, 1568)[j])                                           # three coins
s.fire(at(29, 0), END - .6, .020); rub(at(29, 2.05), .65, .030, 200, 1800); rub(at(29, 3.95), 1.05, .055, 200, 1800); s.drum(at(29, 4.95), .36, 40); s.drum(at(29, 7.0), .24, 44)
s.s *= .72; s.write('act3')
