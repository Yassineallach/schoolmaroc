"""Sound of act 2."""
import act2 as V; from son import *
s = Son(V.A, V.END, 0); at = V.at; r = s.rng
for a, b in ((0, .9), (.8, 1.9), (V.CARTE, V.CARTE + 1.05), (V.VILLAGE, V.VILLAGE + .7), (V.MELE, V.MELE + 1.5), (V.CARTE2, V.CARTE2 + .95), (V.EAU, V.EAU + .95), (V.SCRIBE, V.SCRIBE + .9), (V.BRUME, V.BRUME + 1.0), (V.SCRIBE2, V.SCRIBE2 + .8), (V.CREVETTE, V.CREVETTE + .7), (V.COUR, V.COUR + 1.0), (V.CARTE3, V.CARTE3 + .95), (V.PAYSANS, V.PAYSANS + 1.2), (V.CARTE4, V.CARTE4 + .65), (V.NOBLES, V.NOBLES + 1.1), (V.SCRIBE3, V.SCRIBE3 + .8), (V.COLLINE, V.COLLINE + .95), (V.TUMULUS, V.TUMULUS + 1.0), (V.DEUXT, V.DEUXT + .8), (V.JAPON, V.JAPON + .8), (V.VALLEE, V.VALLEE + 1.15), (V.NUIT, V.NUIT + .75), (V.VISAGES, V.VISAGES + 1.3), (V.BARBES, V.BARBES + 1.3)): s.pen(a, b)
for t, d, g in ((V.YAYOI, .7, .035), (V.JOMON, .55, .035), (at(13, 2.05), .75, .05), (at(13, 2.9), .6, .05), (V.DEUX, .95, .05), (V.BARBARE, .65, .055), (V.MOT, 1.9, .05), (V.EMISHI, .95, .05), (V.COREE - .5, .9, .018), (V.YAYOI + .4, 1.5, .022), (V.REPOUSSE, 1.3, .022), (V.CONTINENT, 1.9, .02), (V.NORDEST, 2.6, .016), (V.ROUTE, 2.0, .045), (V.GROUPES + .7, 1.2, .02)): s.brush(t, t + d, g)
for t, d in ((V.CHEFS - .25, 1.1), (V.VOL - .15, 1.15), (V.FRERES - .1, .85)): s.brush(t, t + d, .04)
s.fire(V.VILLAGE + .3, V.CARTE2, .045); s.wind(V.MELE, V.CARTE2 + .2, .035, 250, 1100); s.water(V.EAU + .3, V.SCRIBE + .2, .035)
for i, t in enumerate((V.EAU + 1.1, V.ANCETRE - .25)):                                                                      # the drop that falls from his hand
    u = np.arange(int(.35 * SR)) / SR; s.put(np.sin(2 * np.pi * (620 * u + 900 * u ** 2)) * np.exp(-u * 17), t, (.05, .15)[i]); s.hiss(t, .25, (.01, .03)[i], 1500, 5000)
s.wind(V.BRUME + .2, V.SCRIBE2 + .3, .085); s.metal(V.ESPRITS + .05, .035, 250); s.hiss(V.ESPRITS - .2, 1.6, .035, 900, 4200)
s.mallet(V.ETAT - .2, .05, 240); s.drum(V.ROUTE, .30); s.drum(V.ROUTE + 1.0, .24); s.drum(V.ROUTE + 2.0, .36); s.wind(V.PAYSANS + .5, V.CARTE4, .035, 250, 1100); s.stamp(V.EMISHI + .95, .28)
for i in range(13): s.crack(V.GROUPES + .05 * i, .10 * r.uniform(.6, 1.1), 700, 3800, .05)
s.fire(V.NOBLES + .5, V.SCRIBE3, .035); s.drum(V.SANG + .25, .40); s.metal(V.SANG + .3, .03, 190); s.drum(V.DORMIR + .25, .30); s.drum(V.LUI + .1, .42); s.metal(V.LUI + .1, .04, 320)
for t in V.COLLINE + .9 + np.array([0, .33, .66, 1.15, 1.5]): s.hiss(t, .2, .05, 1800, 6000)                                # the archaeologist's brush
s.wind(V.COLLINE + .2, V.VALLEE, .035, 250, 1000)
for t in V.TUMULUS + np.array([.1, .28, .5, .68, .9, 1.1]): s.thud(t, .10 * r.uniform(.7, 1.1), 80, 900, .14)               # stones laid one by one
s.hiss(V.ECART, 2.3, .028, 300, 1500); s.thud(V.ECART + 2.3, .16, 60, 700, .2)
s.hooves(V.ATTAQUE - .2, V.ALLIES - .1, .15); s.arrow(V.ATTAQUE + 1.15, .16); s.mallet(V.ALLIES + .45, .06, 620); s.mallet(V.ALLIES + .52, .05, 700); s.water(V.ALLIES - .2, V.NUIT + .2, .03)
s.wind(V.NUIT, V.VISAGES + .2, .05, 200, 800); s.fire(V.FEUX, V.VISAGES + .1, .07)
for i in range(7): s.hiss(V.FEUX + .30 * i, .22, .05 * (1 - .09 * i), 400, 2600)
s.wind(V.BARBES + .8, V.END, .05, 300, 1300)
s.score([(0, 'calm'), (V.SCRIBE, 'temple'), (V.NOBLES, 'shadow'), (V.COLLINE, 'calm'), (V.NUIT, 'elegy')]); s.write('act2')
