"""The sound of act 4 in charcoal."""
import wave
from film_sound import *
A, t = {}, 0.
for k in range(33, 42): A[k] = t; w = wave.open(f'{O}/audio/{k}.wav'); t += w.getnframes() / w.getframerate()
s = Track(A, t + 1.2, 201.4); at = s.at
for o in (3.95, 6.9, 12.8, 18.7, 23.75, 26.5, 35.7, 38.85, 44.8, 56.4): s.hiss(o - .05, .6, .035, 1200, 7000)                                     # chalk wipes
def thunder(t, g):
    s.crack(t, g * .5, 300, 5000, .25); x = s.band(2.6, 28, 160); u = np.linspace(0, 1, len(x)); s.put(x * np.exp(-u * 4) * np.minimum(1, u * 30) * (.7 + .3 * np.sin(u * 31)), t + .05, g * 1.6)
def creak(t0, t1, g, lo=180, hi=900):
    n = int((t1 - t0) * 26)
    for i in range(n): s.crack(t0 + (t1 - t0) * (i / n) ** .85, g * s.rng.uniform(.4, 1), lo, hi, .05)
s.fire(0, 3.9, .016); s.drum(at(33, 2.0), .28, 52); s.drum(at(33, 3.32), .40, 44)                                                                   # the emperor
s.wind(4.0, 7.0, .035); s.drum(at(33, 6.32), .44, 38)
s.fire(7.0, 12.9, .035); s.drum(at(34, 2.16), .42, 46); s.chalk(at(34, 2.1), at(34, 2.75), 9, .04); thunder(at(34, 3.44), .32); s.metal(at(34, 4.64), .05, 330)
s.wind(12.8, 18.7, .022); creak(at(35, 3.25), at(35, 4.5), .09); s.drum(at(35, 3.48), .34, 42); s.drum(at(35, 2.6), .24, 50)                         # the gate
r = s.band(8.5, 200, 1000); u = np.linspace(0, 1, len(r)); g = np.interp(u * 8.5, [0, .8, 1.6, 5, 7, 8.5], [0, .5, 1, 1, .15, 0]); s.put(r * g * (.6 + .4 * np.sin(u * 8.5 * 9)), at(35, 3.4), .05)  # the feast behind it, then sleep
x = s.band(4.6, 500, 3200); u = np.linspace(0, 1, len(x)); s.put(x * np.minimum(1, np.minimum(u * 12, (1 - u) * 6)) * (.7 + .3 * np.sin(u * 160)), 18.9, .045)                                        # the poison is poured
s.fire(18.8, 23.7, .03); s.drum(at(36, 1.12), .36, 44); s.drum(at(36, 3.82), .30, 40)
for i, q in enumerate((5.55, 6.10, 6.55, 7.12)): s.metal(at(36, q) - .05, .06, 720 + 60 * i); s.hiss(at(36, q), .35, .06, 400, 3500); s.drum(at(36, q), .30 + .03 * i, 50 - 2 * i)                     # one by one
s.fire(26.6, 30.6, .035)
for q in (.5, 2.0): x = s.band(1.3, 60, 420); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** 1.4, at(37, q), .12)                                                                          # he snores
s.metal(at(37, 3.1), .13, 560); s.drum(at(37, 2.76), .32, 46)
s.hiss(at(37, 3.80), .30, .16, 900, 9000); s.metal(at(37, 3.96), .16, 880); s.drum(at(37, 3.98), .60, 36); s.thud(at(37, 4.42), .5)                                                                       # the blow
s.wind(31.2, 39.0, .02); s.fire(31.4, 38.9, .025); s.drum(at(38, 2.64), .55, 38); s.hiss(at(38, 2.5), .5, .04, 200, 1600); s.drum(at(38, 3.5), .34, 44)                                                  # the eyes
x = s.band(3.3, 160, 1100); u = np.linspace(0, 1, len(x)); s.put(x * (.5 + .5 * np.sin(u * 3.3 * 7.5)) * np.minimum(1, np.minimum(u * 6, (1 - u) * 6)), 35.6, .09)                                      # the hair
s.drum(at(38, 4.54), .36, 46); s.drum(at(38, 5.08), .36, 46); s.metal(at(38, 6.02), .20, 640); s.crack(at(38, 6.02), .5, 300, 5000, .12); s.drum(at(38, 6.02), .55, 38); s.metal(at(38, 6.95), .12, 720); s.crack(at(38, 6.95), .25, 300, 5000, .10)
s.wind(38.9, 44.9, .03)
for i in range(9): s.crack(at(39, .1) + i * .58, .10 * (1 - i * .085), 500, 3000, .10); s.thud(at(39, .1) + i * .58, .10 * (1 - i * .08))                                                                  # steps going away
s.metal(at(39, 4.2), .06, 262); s.drum(at(39, 3.66), .32, 42)
s.fire(44.9, 50.6, .025); s.drum(at(40, 1.48), .46, 40); s.drum(at(40, 2.92), .38, 44); x = s.band(1.8, 900, 6000); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** 1.5, at(40, 5.4), .035)  # night turns into morning
for i, q in enumerate((6.3, 6.95, 7.4)): s.metal(at(40, q), .05, (524, 660, 784)[i])
for q in s.rng.uniform(51.6, 56.2, 9):                                                                                                                                                                     # a few birds
    for j in range(3): n = int(.07 * SR); v = np.arange(n) / SR; s.put(np.sin(2 * np.pi * (3300 * v + 5200 * v ** 2)) * np.sin(np.pi * np.arange(n) / n) ** 2, q + j * .10, .010)
s.metal(at(41, 3.72), .07, 784); s.metal(at(41, 3.86), .05, 1046)
s.fire(56.5, 60.4, .045); s.wind(56.5, 59.4, .05, 260, 1500); s.drum(at(41, 5.45), .40, 44); s.drum(at(41, 6.2), .46, 40); s.hiss(at(41, 6.2), 1.4, .06, 500, 5000); s.metal(at(41, 7.0), .05, 392)
s.s *= .65; s.write('act4')
