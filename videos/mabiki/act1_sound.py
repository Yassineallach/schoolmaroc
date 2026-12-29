"""The sound of act 1: the voice, the act's music (score.py), and what is seen (flame, chalk, brush, earth, door)."""
from film_sound import *
import act1 as a1
A, END = a1.A, a1.END; s = Track(A, END, HERE + '/out/score/act1.wav'); at = s.at
for c in a1.SC[1:]: s.hiss(c.on - .05, .6, .032, 1200, 7000)                                                              # chalk wipes
s.fire(0, 7.1, .022); s.drum(at(1, 3.2), .30, 44); s.chalk(at(1, 3.15), at(1, 4.05), 10, .035); s.drum(at(1, 5.25), .24, 40)
for q in s.rng.uniform(at(2, 1.2), at(2, 8.2), 11):                                                                       # morning birds
    for j in range(3): n = int(.07 * SR); v = np.arange(n) / SR; s.put(np.sin(2 * np.pi * (3300 * v + 5200 * v ** 2)) * np.sin(np.pi * np.arange(n) / n) ** 2, q + j * .10, .008)
s.wind(at(2, 0), at(2, 8.6), .016, 200, 1200); s.chalk(at(2, 4.0), at(2, 4.75), 8, .03); s.drum(at(2, 4.1), .22, 50)
s.fire(at(3, -.1), at(3, 7.0), .024); s.drum(at(3, 3.42), .26, 60); s.hiss(at(3, 3.78), .38, .10, 500, 5000); s.drum(at(3, 3.92), .46, 38)       # the third lamp goes out
s.chalk(at(4, .1), at(4, 1.5), 22, .035); s.hiss(at(4, 1.6), 1.2, .05, 250, 2600); s.drum(at(4, 1.76), .36, 44); s.hiss(at(4, 3.3), 1.1, .045, 250, 2600); s.drum(at(4, 3.9), .26, 48); s.fire(at(4, 1.7), at(4, 8.4), .016)
s.wind(at(5, 0), at(5, 5.7), .022, 260, 1800); s.drum(at(5, 4.1), .26, 42); s.hiss(at(5, 3.95), 1.3, .025, 400, 3000)
s.fire(at(6, 0), at(6, 6.3), .018); s.drum(at(6, 2.36), .34, 46)
for i in range(16): s.brush(at(6, 2.15 + i * .147), at(6, 2.15 + i * .147 + .12), .040)                                  # sixteen strokes of the brush
s.hiss(at(6, 5.2), .8, .025, 900, 5000)
s.wind(at(7, 0), at(7, 6.7), .020, 160, 900); s.hiss(at(7, 4.0), 1.1, .030, 300, 2400)                       # the sleeve comes in
for q in (1.3, 1.75, 2.2): s.crack(at(7, q), .03, 600, 3500, .16)                                                           # leaves rubbing
x = s.band(.55, 60, 700); s.put(x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** .7, at(7, 5.5), .13)                       # the earth lets go
for q in s.rng.uniform(at(7, 5.6), at(7, 6.3), 16): x = s.band(s.rng.uniform(.03, .08), 200, 1800); s.put(x * np.linspace(1, 0, len(x)) ** 2, q, s.rng.uniform(.02, .05))
s.drum(at(7, 5.62), .36, 44); s.wind(at(7, 6.7), at(8, .9), .045, 300, 3000)
s.fire(at(8, .7), at(9, -.1), .040)
for i, q in enumerate((2.62, 2.86, 3.10, 3.34)): s.hiss(at(8, 2.58 + .26 * i), .42, .055, 900, 6000); s.drum(at(8, 2.62 + .26 * i), .12, 88 - 5 * i)              # one bowl less
for i, q in enumerate((4.66, 4.92, 5.20)): s.metal(at(8, q), .022, (392, 440, 523)[i])
s.fire(at(9, -.1), at(9, 2.8), .030); s.drum(at(9, 1.9), .40, 38)
s.wind(at(10, 0), at(10, 8.4), .018, 160, 800); s.wind(at(10, -.1), at(10, 8.5), .020, 2500, 9000); s.metal(at(10, 3.05), .030, 262)
for i, q in enumerate(a1.S10.T): s.drum(at(10, q), .15 + .02 * i, 70 - 4 * i); s.hiss(at(10, q) - .03, .35, .022, 500, 3000)                         # the windows, one by one
x = s.band(1.6, 90, 1100); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .6 * (.65 + .35 * np.sin(u * 60)), at(11, .2), .085); s.thud(at(11, 1.58), .22, 80, 700, .25)   # the door slides
s.fire(at(11, .3), END - .6, .018); s.drum(at(11, 2.92), .24, 44); s.put(x[:int(1.05 * SR)] * np.linspace(1, 0, int(1.05 * SR)) ** .4, at(11, 3.95), .085); s.thud(at(11, 5.0), .20, 80, 700, .25); s.drum(at(11, 4.42), .46, 38)       # then the other door
s.s *= .72; s.write('act1')
