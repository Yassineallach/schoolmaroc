"""The sound of act 2 in charcoal."""
import wave
from film_sound import *
A, t = {}, 0.
for k in range(7, 20): A[k] = t; w = wave.open(f'{O}/audio/{k}.wav'); t += w.getnframes() / w.getframerate()
s = Track(A, t + 1.2, 5.0 + 40.166667); at = s.at
ON = (7.0, 12.3, 16.35, 21.3, 27.3, 31.5, 35.4, 41.7, 45.25, 49.8, 56.4, 62.2, 71.95)
for o in ON: s.hiss(o - .05, .6, .035, 1200, 7000)                                             # chalk wipes
s.fire(0, at(7, 4.95), .025); s.drum(at(7, 1.3), .26, 60); s.hiss(at(7, 4.8), .6, .07, 250, 2500); s.drum(at(7, 5.6), .40, 42)       # the shadow's horns; the lamp out; the eyes
s.fire(7.1, 12.4, .075); s.wind(7.1, 12.4, .05, 60, 300); s.hiss(at(8, 3.0), 1.2, .05, 300, 3000); s.drum(at(8, 4.0), .34, 60); s.drum(at(8, 4.74), .42, 46)
s.fire(12.4, 16.4, .045); s.drum(at(9, 1.0), .28, 44); s.drum(at(9, 1.76), .40, 40); s.chalk(at(9, 2.18), at(9, 2.95), 9, .04)
s.metal(at(10, .72), .05); s.drum(at(10, 1.44), .30, 50); s.wind(16.4, 21.3, .03); s.drum(at(10, 2.34), .42, 44); s.crack(at(10, 3.2), .07, 200, 1800, .2)
for i in range(12): s.thud(21.75 + i * .52, .055 + .01 * (i % 2), 80, 700, .25)                 # the file of the dead, step after step
s.fire(21.4, 27.3, .04); s.drum(at(11, 3.0), .30, 46); s.drum(at(11, 4.3), .34, 60); s.drum(at(11, 5.0), .38, 42)
for h in (.62, 1.72, 2.55, 3.42):
    s.thud(at(12, h), .20)
    for j in range(5): s.crack(at(12, h) + j * .035, .06 * s.rng.uniform(.4, 1))
s.fire(27.4, 31.5, .04)
for i in range(7): s.drum(at(13, .1 + .46 * i), .24 + .02 * i, 54); s.thud(at(13, .33 + .46 * i), .05, 80, 600, .2)                   # an army on the march
s.fire(31.6, 35.4, .03)
s.fire(35.5, 41.7, .018); s.drum(at(14, 1.78), .28, 48); s.hiss(at(14, 1.75), 1.2, .03, 1500, 7000); s.hiss(at(14, 4.0), 1.2, .05, 250, 2600); s.drum(at(14, 4.66), .36, 60); s.drum(at(14, 5.24), .44, 42)
s.wind(41.8, 45.4, .04)
for i in range(5): s.drum(at(15, .28 + .668 * i), .30, 44)                                      # his steps
for q in (1.55, 1.72, 1.95, 2.18, 2.42, 2.68, 3.0): s.crack(at(15, q), .05, 300, 2500, .07)     # doors shut, one after the other
s.fire(45.3, 49.9, .035); s.drum(at(15, 6.3), .30, 42); s.drum(at(15, 7.36), .40, 40)
s.fire(49.9, 56.4, .010)
for i in range(9): s.brush(at(16, 3.3 + i * .185), at(16, 3.3 + i * .185 + .17), .05)           # the brush writes the character
s.wind(at(16, 5.1), at(16, 6.6), .05); s.drum(at(16, 5.86), .32, 42)
for i in range(18): s.brush(at(17, .15 + i * .17), at(17, .15 + i * .17 + .13), .022)
for q in (3.5, 4.36, 5.2): s.drum(at(17, q), .24, 58)
s.wind(62.3, 71.9, .045)
for q, f in ((.9, 60), (1.7, 58), (2.6, 56), (3.5, 54)): s.drum(at(18, q), .16, f)
for i, q in enumerate((6.95, 7.36, 7.66, 8.05, 8.44)): s.drum(at(18, q), .26 + .03 * i, 60 - 4 * i); s.hiss(at(18, q) - .05, .4, .03, 300, 2500)
s.hiss(at(19, 3.4), 2.4, .05, 200, 1800); s.drum(at(19, 4.86), .36, 46); s.drum(at(19, 5.58), .48, 40)
s.s *= .65                                                                                    # under the voice, as in act 1
s.write('act2')
