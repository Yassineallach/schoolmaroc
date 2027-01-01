"""The sound of act 9: the voice, the act's music (score.py), and what is seen (wind, brush, pinwheel, dawn, chimneys, register, horns, chalk, leaves)."""
from film_sound import *
import act9 as a9
A, END = a9.A, a9.END; s = Track(A, END, HERE + '/out/score/act9.wav', 91); at = s.at
for c in a9.SC[1:]: s.hiss(c.on - .05, .55, .026, 1200, 7000)                                                             # chalk wipes
def rub(t, d, g, lo=140, hi=1300): x = s.band(d, lo, hi); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .7 * (.7 + .3 * np.sin(u * 40)), t, g)
rr = np.random.default_rng(91)
def bird(t, g=.005, f=2637): s.metal(t, g, f); s.metal(t + .09, g * .8, f * 1.19); s.metal(t + .20, g * .6, f * 1.06)
# 81: wind in the grass, a bright morning
s.wind(0, at(82, 0), .034, 320, 2600); s.wind(at(81, .8), at(81, 3.4), .030, 600, 4200); s.wind(at(81, 3.6), at(81, 6.4), .026, 600, 4200)
for q in (.7, 2.1, 4.9): bird(at(81, q))
for i, f in enumerate((587, 740, 880, 1175)): s.metal(at(81, 2.8 + .15 * i), .013, f)
# 82: the brush; the pinwheel ticks, slower and slower, then nothing
s.fire(at(82, 0), at(82, 4.8), .013)
for w in (.35, 1.2, 2.05):
    for q in np.arange(0, .66, .11): rub(at(82, w + q), .09, .017, 1400, 6000)
ang = [a9.S82.angle(a9.S82, u) for u in np.arange(0, 4.4, .01)]
for i in range(1, len(ang)):
    if int(np.floor(ang[i] / (np.pi / 4))) != int(np.floor(ang[i - 1] / (np.pi / 4))): s.crack(at(82, i * .01), .016, 1500, 5200, .025)
s.drum(at(82, 4.35), .34, 40)
# 82b: water, the little flame, then the birds of the morning
s.fire(at(82, 4.8), at(83, 0), .012); s.wind(at(82, 4.9), at(83, 0), .010, 160, 800)
for q in (5.2, 5.33): s.metal(at(82, q), .006, 1320)
for q in (7.0, 7.9, 8.5): bird(at(82, q), .005, 2349)
# 83, 84: dusk; each chimney that stops
s.wind(at(83, 0), at(84, 4.7), .022, 160, 1100)
for q, f in ((1.7, 392), (2.35, 349), (3.55, 311), (3.95, 294), (4.25, 262)): s.metal(at(84, q), .018, f); s.hiss(at(84, q), .6, .008, 500, 2400)
# 84: a finger on the page, the names go
s.fire(at(84, 4.7), at(85, 0), .012); s.wind(at(84, 4.8), at(85, 0), .014, 300, 1800)
for q in (.3, .9): s.drum(at(84, 4.78 + q), .10, 110)
for i in range(14): rub(at(84, 4.78 + 1.25 + .125 * i), .17, .034, 700, 5200)
s.drum(at(84, 7.7), .34, 40)
# 85: the lamp comes near; the horns
s.fire(at(85, 0), at(86, 0), .018); s.metal(at(85, .2), .010, 330)
rub(at(85, 2.35), 1.1, .046, 300, 3000); s.wind(at(85, 2.1), at(85, 3.7), .040, 40, 210); s.drum(at(85, 2.4), .36, 46); s.drum(at(85, 3.25), .72, 34); s.metal(at(85, 3.25), .030, 185); s.metal(at(85, 3.27), .022, 196); s.hiss(at(85, 3.0), .6, .020, 700, 4200)
# 86: morning; three children drawn in chalk, the baby laughs in the light
s.wind(at(86, 0), at(87, 0), .012, 500, 2800); rub(at(86, 2.45), .75, .022, 600, 4600)
for w, f in ((1.0, 587), (5.92, 784), (6.50, 988)):
    for q in np.arange(0, .62, .07): rub(at(86, w + q), .08, .030, 1300, 6800)
    s.metal(at(86, w + .25), .020, f); s.metal(at(86, w + .29), .010, f * 1.5)
for q in (.5, 3.6, 4.5): bird(at(86, q), .004)
# 87: today: leaf after leaf
s.wind(at(87, 0), END - .5, .014, 400, 2400)
for i in range(13): s.metal(at(87, 1.4 + .17 * i), .0085, (587, 659, 740, 880, 988)[i % 5] * (1 if i < 7 else 1.5)); s.crack(at(87, 1.4 + .17 * i), .010, 1800, 5200, .02)
for q in (.4, 2.9): bird(at(87, q), .005)
for i, f in enumerate((587, 880, 1175, 1480)): s.metal(at(87, 4.15 + .14 * i), .020, f)
s.s *= .72; s.write('act9')
