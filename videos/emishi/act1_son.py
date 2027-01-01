"""Sound of act 1."""
import act1 as V; from son import *
s = Son(V.A, V.END, 0); at = V.at
for a, b in ((0, 1.9), (V.ENNEMI, V.ENNEMI + .9), (V.MERCI, V.MERCI + 1.4), (at(2, -.15), at(2, 1.1)), (V.FLEUVE, V.FLEUVE + 1.4), (V.ORDRE, V.ORDRE + .95), (V.CARTE, V.CARTE + 1.15), (V.CRETE, V.CRETE + 1.2), (V.SABRE, V.SABRE + 1.5), (V.CINE, V.CINE + 1.1), (V.DESSIN, V.DESSIN + .75), (V.VILLAGE, V.VILLAGE + .9), (V.VALLEE, V.VALLEE + 3.4), (V.CHANT, V.CHANT + 1), (V.PALAIS, V.PALAIS + 2.1), (V.HON, V.HON + .95), (V.PROV, V.PROV + .95), (V.BUREAU, V.BUREAU + .7), (V.BUREAU + .75, V.BUREAU + 1.6), (V.BORNE, V.BORNE + 1.1)): s.pen(a, b)
for t, d in ((at(1, .25), .7), (V.NOM, .95), (V.EMISHI, .85), (V.HONSHU, .8), (V.MUTSU, .7), (V.DEWA, .6), (V.D712, .6), (V.BORNE + .9, .9)): s.brush(t, t + d, .035)
s.chalk(V.ORDRE + .75, V.MORT - .4, 30, .022, .06); s.brush(V.NORDEST - .4, V.NORDEST + .8, .02); s.brush(V.ROUGE, V.ROUGE + 2.2, .028); s.brush(V.PAYS, V.PAYS + .9, .02)
s.hooves(1.0, V.MERCI - .3, .05); s.hooves(V.FLEUVE, V.ORDRE + .5, .17); s.water(V.FLEUVE + .5, V.ORDRE + .6, .075); s.stamp(V.MORT, .62); s.drum(V.MORT + .02, .35)
s.wind(V.CRETE, V.SABRE + .5, .09); s.fire(V.SABRE + .4, V.CINE, .035); s.drum(V.SHOGUN + .1, .42); s.metal(V.SHOGUN + .1, .035, 300)
s.mallet(V.FILM - .02, .05, 190); s.hiss(V.CINE + .6, V.VILLAGE - V.CINE - .5, .010, 200, 1400); s.fire(V.VILLAGE + .2, V.CHANT + .3, .05); s.wind(V.VILLAGE + .2, V.CHANT + .5, .035, 250, 1100)
for t in V.CHANT + .9 + np.array([0, .42, .84, 1.5, 1.92, 2.5, 2.95, 3.4, 4.1, 4.5]): s.mallet(t, .085 * s.rng.uniform(.7, 1.1), s.rng.choice([340, 420, 510]))
s.stamp(V.AUTORITE, .5); s.wind(V.BORNE + .3, V.END, .05, 300, 1300)
for i in range(3): s.arrow(V.FLECHES + .30 * i, (.42, .46, .52)[i])
s.score([(0, 'shadow'), (V.CARTE, 'calm'), (V.CHANT, 'temple'), (V.BORNE, 'shadow')]); s.write('act1')
