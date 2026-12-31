"""The sound of act 5: the voice, the act's music (score.py), and what is seen (doors, steps, dogs, lamp, rice, water, wind in the ears, straw)."""
from film_sound import *
import act5 as a5
A, END = a5.A, a5.END; s = Track(A, END, HERE + '/out/score/act5.wav', 39); at = s.at
for c in a5.SC[1:]: s.hiss(c.on - .05, .55, .026, 1200, 7000)                                                             # chalk wipes
def water(t0, t1, g): s.wind(t0, t1, g, 260, 1500); s.wind(t0, t1, g * .35, 1500, 5200)
def rub(t, d, g, lo=140, hi=1300): x = s.band(d, lo, hi); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .7 * (.7 + .3 * np.sin(u * 40)), t, g)
s.chalk(.1, 2.1, 24, .028); s.wind(0, at(40, 0), .014, 200, 900)
for w, f in ((5.42, 440), (6.02, 523), (9.22, 698)): s.hiss(at(39, w), .30, .030, 500, 4200); s.metal(at(39, w + .05), .018, f); s.drum(at(39, w + .03), .20, 48)
rub(at(39, 7.75), 1.2, .022, 200, 1800); s.fire(at(39, 5.5), at(40, 0), .010)
s.wind(at(40, 0), at(41, .75), .014, 260, 1500)
for i, q in enumerate(np.arange(.25, 6.2, .235)): s.crack(at(40, q + .03 * s.rng.random()), .020 * s.rng.uniform(.5, 1), 120, 900, .10)                  # bare feet
s.wind(at(40, 2.9), at(40, 4.5), .026, 160, 800); s.drum(at(40, 4.95), .28, 44); rub(at(40, 4.45), .75, .026, 300, 2600)
for i, q in enumerate(np.arange(5.15, 6.3, .105)): s.crack(at(40, q), .016 * s.rng.uniform(.6, 1), 700, 3200, .035)                                     # small paws
s.fire(at(41, .7), at(43, 0), .016); s.metal(at(41, 2.42), .018, 587); s.metal(at(41, 2.78), .018, 698); s.wind(at(41, 3.3), at(41, 4.6), .014, 200, 900)
rub(at(42, .35), .8, .030, 600, 4200); s.hiss(at(42, 1.2), .40, .022, 2600, 9000); s.wind(at(42, 1.75), at(42, 2.7), .022, 200, 1300); s.metal(at(42, 5.0), .016, 523); s.metal(at(42, 5.25), .012, 659)
s.wind(at(43, 0), at(44, 0), .018, 200, 1100); rub(at(43, 1.95), .8, .022, 300, 2400); s.metal(at(43, 3.4), .013, 440); s.metal(at(43, 4.2), .013, 587)
water(at(44, -.1), at(44, 3.7), .022)
for q in np.arange(.1, 3.2, .27): s.metal(at(44, q + .08 * s.rng.random()), .005, s.rng.uniform(1100, 2200))
s.wind(at(44, 2.7), at(44, 4.4), .040, 400, 3200); s.wind(at(44, 3.6), at(45, .1), .024, 900, 5200)
for i, f in enumerate((440, 523, 587, 698)): s.metal(at(44, 3.0 + .27 * i), .014, f)
s.metal(at(44, 6.45), .018, 880); s.metal(at(44, 6.6), .012, 1175)
s.fire(at(45, 0), at(45, 6.2), .016); s.wind(at(45, 2.4), at(45, 4.0), .026, 180, 1000); s.drum(at(45, 2.65), .22, 42)
for q in np.arange(.5, 7.6, 1.35): rub(at(45, q), .9, .011, 180, 900)                                                     # she rocks
s.wind(at(45, 5.0), at(46, 0), .014, 300, 2200); s.metal(at(45, 6.9), .010, 587)
s.wind(at(46, 0), END, .016, 180, 900)
for q in (1.45, 5.25): rub(at(46, q), 1.1, .030, 700, 5200); s.wind(at(46, q + .2), at(46, q + 2.), .018, 500, 3000); s.drum(at(46, q + .1), .18, 42)
s.chalk(at(46, 6.6), at(46, 7.6), 16, .020, .06); s.wind(at(46, 6.7), END, .034, 500, 3400)
s.s *= .72; s.write('act5')
