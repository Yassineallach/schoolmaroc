"""The sound of act 2: the voice, the act's music (score.py), and what is seen (flame, door, chalk, wind, snow, gate)."""
from film_sound import *
import act2 as a2
A, END = a2.A, a2.END; s = Track(A, END, HERE + '/out/score/act2.wav', 12); at = s.at
for c in a2.SC[1:]: s.hiss(c.on - .05, .6, .032, 1200, 7000)                                                              # chalk wipes
def slide(t, d, g=.085, back=False): x = s.band(d, 90, 1100); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .6 * (.65 + .35 * np.sin(u * 52)), t, g); s.thud(t + d - .03, .20, 80, 700, .25)
s.fire(0, 6.9, .022); slide(at(12, 4.6), 1.35); s.wind(at(12, 4.9), at(12, 8.4), .030, 200, 1100); s.drum(at(12, 4.95), .30, 44); s.metal(at(12, 7.7), .020, 523)
s.fire(at(13, 0), at(13, 8.6), .014); s.drum(at(13, 1.5), .26, 46); s.chalk(at(13, 2.4), at(13, 3.2), 16, .035); s.drum(at(13, 3.42), .32, 42); s.chalk(at(13, 4.1), at(13, 5.3), 22, .035); s.drum(at(13, 5.14), .20, 54); s.chalk(at(13, 6.55), at(13, 7.7), 22, .032); s.drum(at(13, 7.72), .24, 50)
s.wind(at(14, 0), at(14, 5.0), .030, 260, 2200); s.drum(at(14, 2.14), .32, 40); s.thud(at(14, 4.52), .10, 120, 900, .16)                    # the persimmon
s.wind(at(15, 0), at(15, 4.3), .014, 200, 900); s.drum(at(15, 2.44), .40, 38)
for q in (.35, .95, 1.55, 2.15, 2.95, 3.6): s.crack(at(15, q), .035, 200, 1600, .16)                                          # steps in the earth
x = s.band(.7, 180, 900); s.put(x * np.sin(np.pi * np.linspace(0, 1, len(x))) * (.5 + .5 * np.sin(np.linspace(0, 90, len(x)))), at(15, 2.40), .07)            # the pole creaks
s.fire(at(16, 0), at(17, 1.5), .020)
for w in (.45, 1.15, 1.95, 2.60): s.chalk(at(16, w), at(16, w) + .45, 7, .035)
for i, w in enumerate((8.4, 9.0, 9.6, 10.2)): s.metal(at(16, w), .020, (330, 392, 440, 523)[i])
s.fire(at(17, 1.5), at(18, -.1), .018)
for j in range(9): s.chalk(at(17, 2.45) + .185 * j, at(17, 2.45) + .185 * j + .25, 3, .034); s.drum(at(17, 2.50) + .185 * j, .10 + .012 * j, 78 - 4 * j)       # nine children, one by one
s.chalk(at(17, 5.05), at(17, 5.5), 7, .035); s.thud(at(17, 6.52), .26, 60, 700, .3); s.metal(at(17, 6.54), .030, 880)
s.fire(at(18, 0), at(18, 8.3), .022); s.wind(at(18, 0), at(18, 5.9), .028, 200, 1100); slide(at(18, 4.8), 1.35, .09); s.drum(at(18, 6.12), .42, 38)
s.hiss(at(19, 2.35), .7, .040, 500, 4200); s.fire(at(19, 2.5), at(19, 5.05), .022); s.wind(at(19, 3.75), at(19, 4.8), .030, 400, 2600); s.hiss(at(19, 4.98), .38, .10, 500, 5000); s.drum(at(19, 5.14), .44, 38)
s.fire(at(20, 0), at(20, 8.5), .040); s.drum(at(20, 5.0), .24, 44); s.chalk(at(20, 6.55), at(20, 7.4), 16, .035)
for q in (.8, 2.6, 4.3, 5.9): x = s.band(.35, 300, 1500); s.put(x * np.sin(np.pi * np.linspace(0, 1, len(x))) * (.5 + .5 * np.sin(np.linspace(0, 60, len(x)))), at(20, q), .022)      # the rope
s.fire(at(21, 0), at(21, 4.4), .018); s.wind(at(21, .6), at(21, 4.5), .018, 300, 2600); s.drum(at(21, 2.32), .34, 40)
s.fire(at(22, 0), at(22, 2.7), .024); s.drum(at(22, 1.8), .22, 44); s.hiss(at(22, 2.58), .38, .10, 500, 5000); s.drum(at(22, 2.72), .48, 36); s.wind(at(22, 2.8), at(23, 0), .018, 160, 800)
for i, w in enumerate((5.80, 6.75, 7.36)): s.hiss(at(22, w - .08), .32, .038, 900, 4000); s.drum(at(22, w + .02), .14, 70 - 6 * i)          # blanket, food, water: wiped away
s.wind(at(23, -.1), END - .3, .040, 220, 1500); s.wind(at(23, 0), END - .5, .010, 3000, 9000); s.drum(at(23, 2.8), .24, 44)
x = s.band(1.3, 140, 800); u = np.linspace(0, 1, len(x)); s.put(x * np.sin(np.pi * u) ** .7 * (.45 + .55 * np.sin(u * 95)), at(23, 6.2), .075); s.thud(at(23, 6.15), .18, 80, 700, .22); s.drum(at(23, 7.5), .26, 50); s.fire(at(23, 7.0), END - .5, .016)       # the gate
s.s *= .72; s.write('act2')
