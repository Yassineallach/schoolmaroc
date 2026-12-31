"""The sound of act 6: the voice, the act's music (score.py), and what is seen (snow, cloth, cord, flame, door, kittens, water, balance, wheel)."""
from film_sound import *
import act6 as a6
A, END = a6.A, a6.END; s = Track(A, END, HERE + '/out/score/act6.wav', 47); at = s.at
for c in a6.SC[1:]: s.hiss(c.on - .05, .55, .026, 1200, 7000)                                                             # chalk wipes
def water(t0, t1, g): s.wind(t0, t1, g, 260, 1500); s.wind(t0, t1, g * .35, 1500, 5200)
def rub(t, d, g, lo=140, hi=1300): x = s.band(d, lo, hi); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .7 * (.7 + .3 * np.sin(u * 40)), t, g)
for i, w in enumerate(a6.S47.T): s.chalk(at(47, w), at(47, w + .8), 12, .028); s.drum(at(47, w + .05), .18, 44)
s.fire(0, at(48, 0), .010)
s.wind(at(48, 0), at(49, 0), .024, 240, 1400); s.fire(at(48, 0), at(48, 2.9), .016); s.fire(at(48, 4.6), at(49, 0), .014); s.wind(at(48, 2.6), at(48, 4.2), .036, 160, 900)
rub(at(49, .25), .7, .026, 500, 4000)
for w in (.75, 1.35, 1.95, 2.55): s.chalk(at(49, w), at(49, w + .7), 10, .024)
s.fire(at(49, 5.2), at(50, 0), .014); s.drum(at(49, 5.6), .20, 42); s.wind(at(49, 5.4), at(50, 0), .012, 200, 900); rub(at(49, 6.35), .8, .030, 500, 4200)
s.wind(at(50, 0), at(51, 0), .022, 200, 1300); s.metal(at(50, 2.8), .016, 587); s.wind(at(50, 5.2), at(50, 7.0), .034, 300, 2600); rub(at(50, 6.3), .5, .024, 500, 3200); s.drum(at(50, 6.75), .24, 42); s.wind(at(50, 7.8), at(50, 10.4), .024, 140, 700)
s.fire(at(51, 0), at(52, 0), .020); s.wind(at(51, 0), at(51, 1.2), .030, 140, 800); s.metal(at(51, 1.2), .016, 1175); s.metal(at(51, 1.36), .014, 1397); s.drum(at(51, 2.75), .32, 40); s.drum(at(51, 2.95), .26, 46)
s.fire(at(52, 0), at(53, 0), .014); s.metal(at(52, .6), .015, 523); s.metal(at(52, 1.1), .015, 659)
rub(at(52, 3.05), 1.0, .052, 160, 1500); s.drum(at(52, 4.0), .24, 52); rub(at(52, 6.45), .8, .058, 160, 1500); s.drum(at(52, 7.2), .40, 56); s.crack(at(52, 7.2), .06, 200, 1500, .12)
s.wind(at(53, 0), at(54, 0), .010, 500, 3000)
for i in range(6): q = 3.55 + .36 * i; s.chalk(at(53, q), at(53, q + .4), 6, .024); rub(at(53, q + .3), .25, .020, 900, 5200); s.metal(at(53, q + .32), .012, (523, 587, 659, 784, 880, 1047)[i])
water(at(54, -.1), at(55, 0), .020); s.wind(at(54, 0), at(55, 0), .016, 500, 3200)
for i, f in enumerate((440, 523, 587, 698)): s.metal(at(54, 2.6 + .24 * i), .012, f)
s.metal(at(54, 5.45), .022, 1047); s.metal(at(54, 5.6), .013, 784); water(at(54, 5.4), at(54, 7.2), .034)
rub(at(55, 3.0), .7, .028, 180, 900); s.metal(at(55, 3.75), .018, 392); s.metal(at(55, 3.9), .012, 466); rub(at(55, 5.25), .8, .022, 180, 900); s.metal(at(55, 5.9), .012, 440); s.drum(at(55, 3.8), .22, 48)
for q in np.arange(.2, 6.2, 2.1): rub(at(56, q), 1.5, .009, 200, 900)                                                    # they breathe
s.metal(at(56, 4.0), .014, 587); s.metal(at(56, 4.35), .014, 698); s.metal(at(56, 5.05), .010, 880); s.hiss(at(56, 5.7), 1.0, .034, 1500, 8000)
s.fire(at(57, 0), END, .012); p = [a6.S57.pos(None, u) * 12 for u in np.arange(.5, 5.9, .004)]; last = -1                 # one tick for each animal the light reaches
for u, v in zip(np.arange(.5, 5.9, .004), p):
    k = int(np.floor(v + .5))
    if k != last: s.crack(at(57, u), .036, 500, 3200, .05); last = k
s.drum(at(57, 5.72), .40, 40); s.wind(at(57, 5.7), at(57, 7.5), .024, 160, 900); s.hiss(at(57, 6.7), .5, .014, 1500, 6000)
s.s *= .72; s.write('act6')
