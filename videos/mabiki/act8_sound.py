"""The sound of act 8: the voice, the act's music (score.py), and what is seen (paper, food, spade, gold, altar, smoke, wheel, candles)."""
from film_sound import *
import act8 as a8
A, END = a8.A, a8.END; s = Track(A, END, HERE + '/out/score/act8.wav', 61); at = s.at
for c in a8.SC[1:]: s.hiss(c.on - .05, .55, .026, 1200, 7000)                                                             # chalk wipes
def rub(t, d, g, lo=140, hi=1300): x = s.band(d, lo, hi); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .7 * (.7 + .3 * np.sin(u * 40)), t, g)
rr = np.random.default_rng(81)
# 67: the scroll is pulled open, the brush writes
rub(at(67, .05), 3.3, .030, 900, 6500); rub(at(67, .1), 3.1, .018, 120, 600)
for q in (.5, 1.1, 1.6, 2.2, 2.8): s.crack(at(67, q), .020, 1200, 5200, .04)
rub(at(67, 3.3), .8, .024, 600, 4600)
# 68: the thin porridge runs
s.fire(at(68, 0), at(69, 0), .016); s.wind(at(68, 0), at(68, 7.3), .011, 500, 2600)
for q in np.arange(.1, 7.2, .17): s.metal(at(68, q + rr.uniform(-.05, .05)), rr.uniform(.001, .003), rr.uniform(700, 1500))
for q in (7.5, 7.85): s.metal(at(68, q), .007, 1175)
# 69: the night comes in, the lamp sinks
s.fire(at(69, 0), at(69, 7), .016); s.wind(at(69, 0), at(70, 0), .016, 160, 900); s.wind(at(69, 1.2), at(69, 3.6), .032, 45, 220); s.drum(at(69, 2.9), .46, 38); s.hiss(at(69, 6.4), .8, .012, 700, 3200); s.drum(at(69, 6.8), .26, 42)
# 70: the spade, the blow, the gold
s.fire(at(70, 0), at(71, 0), .010)
for h in a8.S70.HIT[:2]:
    rub(at(70, h - .04), .26, .085, 180, 2600); s.drum(at(70, h), .30, 62)
    for q in np.arange(.75, 1.3, .07): s.crack(at(70, h + q), rr.uniform(.012, .034), 220, 1800, .04)
s.drum(at(70, 2.58), .62, 46); s.metal(at(70, 2.58), .050, 523); s.metal(at(70, 2.59), .030, 1397); s.crack(at(70, 2.58), .10, 900, 5200, .05)
s.hiss(at(70, 4.35), 1.5, .020, 1500, 8000); s.drum(at(70, 4.55), .36, 52)
for i, f in enumerate((587, 740, 880, 1175, 1480)): s.metal(at(70, 4.55 + .09 * i), .018, f)
# 71: morning
s.wind(at(71, 0), at(72, 0), .016, 500, 2800)
for i, f in enumerate((587, 740, 880, 1175)): s.metal(at(71, 2.1 + .16 * i), .013, f)
for q in (.6, 1.25, 3.4, 4.2): s.metal(at(71, q), .005, 2637); s.metal(at(71, q + .09), .004, 3136)
# 72: an echo
for q, g in ((.45, .022), (1.15, .015), (1.85, .010)): s.metal(at(72, q), g, 440); s.drum(at(72, q), g * 9, 48)
s.fire(at(72, 0), at(73, 0), .012)
# 73: the boy, the bundle, two wooden doors
s.metal(at(73, 1.6), .012, 440); s.metal(at(73, 5.1), .012, 587); s.wind(at(73, 0), at(73, 8), .012, 160, 700)
rub(at(73, 7.98), 1.1, .042, 160, 1100); rub(at(73, 8.05), .8, .016, 900, 3400); s.drum(at(73, 7.98), .20, 88); s.drum(at(73, 9.15), .42, 44); s.metal(at(73, 8.9), .022, 392); s.metal(at(73, 8.94), .014, 587); s.fire(at(73, 8.5), at(74, 0), .016)
# 74: three rows
for w, f in zip((1.40, 2.35, 3.05), (294, 262, 220)): s.wind(at(74, w), at(74, w + 1.3), .022, 300, 2600); rub(at(74, w), .7, .018, 900, 5200); s.metal(at(74, w + .2), .016, f)
s.drum(at(74, 4.9), .38, 42)
# 75: coins, the bell bowl, the smoke
s.fire(at(75, 0), at(76, 0), .014); s.metal(at(75, 1.8), .014, 1661); s.metal(at(75, 1.87), .010, 1865)
for f, g in ((262, .060), (523, .028), (785, .014)): s.metal(at(75, 3.05), g, f)
s.wind(at(75, 3.4), at(75, 6.0), .026, 240, 1500)
# 76: the heavy wheel; a light leaves; the rite again and again
s.wind(at(76, 0), at(77, 0), .030, 40, 170)
for q in np.arange(.5, 9.4, .88): s.crack(at(76, q), .030, 160, 900, .09); s.drum(at(76, q), .10, 58)
for i, f in enumerate((587, 659, 784, 880, 1175)): s.metal(at(76, 5.3 + .24 * i), .013, f)
for q, g in ((6.75, .9), (8.28, 1.), (9.05, .9)):
    for f, k in ((262, .050), (523, .024), (785, .012)): s.metal(at(76, q), k * g, f)
# 77: the flame goes from hand to hand
s.fire(at(77, 0), at(78, 0), .014)
for w, f in ((2.85, 784), (7.35, 1047)): s.hiss(at(77, w - 1.), 1., .010, 1500, 7000); s.hiss(at(77, w - .05), .4, .030, 700, 4200); s.metal(at(77, w), .016, f)
s.metal(at(77, 3.9), .014, 392)
# 78: a hand wipes the rows away
for w in (1.45, 2.2, 2.95):
    for i in range(3): rub(at(78, w + .22 * i), .25, .044, 500, 5200)
s.wind(at(78, 0), at(79, 0), .014, 200, 1000); s.drum(at(78, 3.7), .36, 38)
# 79: candle after candle; then the small lamp
s.fire(at(79, 0), at(80, 0), .016)
for i, w in enumerate((2.45, 2.60, 2.85, 3.02, 3.20, 3.38, 3.55, 3.72)): s.hiss(at(79, w), .22, .022, 900, 5200); s.metal(at(79, w + .03), .010, (587, 659, 740, 880, 988, 1175, 1319, 1480)[i])
s.hiss(at(79, 5.28), .4, .030, 700, 4200); s.drum(at(79, 5.38), .46, 38)
# 80: a light on the lacquer, and two pairs less
s.fire(at(80, 0), END, .012)
for i in range(20): s.metal(at(80, 1.55 + .13 * i), .0055, (880, 988, 1175, 1319)[i % 4])
for w in (5.45, 6.15):
    for i in range(2): rub(at(80, w + .2 * i), .26, .050, 500, 5200)
s.drum(at(80, 7.0), .42, 38)
s.s *= .72; s.write('act8')
