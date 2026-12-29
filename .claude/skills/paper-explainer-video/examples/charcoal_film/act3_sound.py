"""The sound of act 3 in charcoal."""
import wave
from film_sound import *
A, t = {}, 0.
for k in range(20, 33): A[k] = t; w = wave.open(f'{O}/audio/{k}.wav'); t += w.getnframes() / w.getframerate()
s = Track(A, t + 1.2, 5.0 + 40.166667 + 79.233333); at = s.at
for o in (4.45, 9.0, 12.65, 17.0, 22.95, 30.05, 34.85, 41.35, 45.15, 49.05, 55.75, 61.05, 63.9, 71.85): s.hiss(o - .05, .6, .035, 1200, 7000)       # chalk wipes
def thunder(t, g):
    s.crack(t, g * .5, 300, 5000, .25); x = s.band(2.6, 28, 160); u = np.linspace(0, 1, len(x)); s.put(x * np.exp(-u * 4) * np.minimum(1, u * 30) * (.7 + .3 * np.sin(u * 31)), t + .05, g * 1.6)
s.fire(0, 4.5, .04); s.drum(at(20, 2.6), .24, 58); s.drum(at(20, 3.44), .46, 42); s.chalk(at(20, 3.3), at(20, 4.3), 12, .04)
r = s.band(5.2, 700, 7500); u = np.linspace(0, 1, len(r)); s.put(r * np.minimum(1, np.minimum(u * 8, (1 - u) * 8)), 4.3, .032)                       # the rain
for q in s.rng.uniform(4.6, 9.0, 60): s.crack(q, s.rng.uniform(.01, .03), 1500, 6000, .03)
thunder(at(21, 3.70), .30)
s.wind(9.1, 12.7, .018); s.metal(at(22, .3), .045, 262); s.hiss(at(22, 2.0), 1.4, .02, 1500, 5000)                                                 # a small bell in the temple; the light
for q, g in ((4.05, .22), (4.95, .22), (5.4, .16)): s.thud(at(22, q), g)
for q in s.rng.uniform(12.9, 16.6, 14): s.crack(q, .02, 900, 5000, .10)
s.fire(17.1, 23.0, .018); s.brush(at(23, .3), at(23, 2.4), .035)                                                                                     # the scroll unrolls
for i in range(7): s.crack(at(23, 4.7) + i * .22, .05 * (1 - i * .1), 500, 3500, .06)                                                               # the cup rolls away
for i in range(18): s.drum(23.1 + i * .374, .15 if i % 2 else .22, 92 if i % 2 else 70); s.crack(23.1 + i * .374 + .187, .025, 1500, 6000, .04)      # the drums of the feast
s.drum(at(24, 3.5), .32, 46); s.drum(at(24, 5.92), .36, 42); s.hiss(at(24, 4.5), 1., .035, 200, 1800)
s.fire(30.2, 34.9, .02); s.hiss(at(25, 1.35), .8, .04, 300, 1600); s.hiss(at(25, 2.1), .7, .04, 300, 1600)
for i in range(9): s.crack(at(25, 3.45) + i * .085, .07 * s.rng.uniform(.5, 1), 250, 3000, .07)                                                     # the wood goes into the skin
s.drum(at(25, 3.56), .44, 44); s.drum(at(25, 4.2), .40, 40)
s.wind(34.9, 41.5, .035)
for q in (3.05, 4.35, 5.75): s.hiss(at(26, q) - .02, .35, .05, 400, 3500); s.drum(at(26, q), .26, 50)                                                # the lanterns go out
s.fire(41.4, 45.2, .03); x = s.band(3.2, 30, 170); s.put(x * np.linspace(0, 1, len(x)) ** 1.6, at(27, .35), .22); s.drum(at(27, .44), .34, 48)       # his shadow climbs
for i, q in enumerate((1.66, 2.0, 2.46, 2.8, 3.16, 3.46)): s.drum(at(27, q), .20 + .04 * i, 52)                                                      # the heart
s.wind(45.1, 49.3, .055, 220, 1300)
for i in range(8): s.crack(at(28, .15) + i * .30, .04, 900, 5000, .13)                                                                               # steps in the snow
s.fire(49.1, 55.8, .03); s.drum(at(29, 1.4), .34, 44); s.drum(at(29, 4.26), .30, 48)
for i in range(8): s.hiss(at(29, 5.1 + .16 * i) - .03, .22, .05, 600, 5000)
s.drum(at(29, 5.78), .36, 44); s.drum(at(29, 6.08), .42, 40)
s.wind(55.8, 61.0, .03); s.drum(at(30, .8), .46, 40); s.hiss(at(30, .55), 1., .05, 100, 900); s.drum(at(30, 3.92), .32, 44); s.hiss(at(30, 4.78), .4, .06, 300, 3000); s.drum(at(30, 4.92), .40, 40)
s.fire(61.1, 64.0, .05); s.drum(at(30, 6.4), .30, 46); s.drum(at(30, 6.96), .38, 42)
s.wind(63.9, 71.9, .035); thunder(at(31, 1.42), .34); thunder(at(31, 2.2), .24)
for i in range(16): s.drum(at(31, 3.7) + i * .235, .10 + .012 * i, 56); s.hiss(at(31, 3.7) + i * .235, .2, .014, 700, 5000)                         # the torches climb
s.fire(71.9, 76.9, .075)
for q, g in ((.05, .36), (.92, .34), (1.92, .46), (2.8, .36), (3.3, .48)): s.drum(at(32, q), g, 46)
r = s.band(4.6, 180, 900); u = np.linspace(0, 1, len(r)); s.put(r * np.sin(np.pi * u) ** .7 * (.6 + .4 * np.sin(u * 40)), 72.0, .05)               # the crowd
s.s *= .65; s.write('act3')
