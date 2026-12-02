"""Acte 1, directed camera (a test of the user's « infinite canvas documentary » brief).

The pen still reveals every drawing; the camera is choreographed instead of travelling stop to
stop: it opens tight on the rope's knot and pulls back to the hands, drifts wide so the globe
appears small in the corner (« à travers le monde »), crosses to the globe and dives into its
Atlantic, comes out over the large map, follows the dashed triangle and then the crossing (a small
caravel on the ocean), pulls far back to show everything drawn so far (« ces répercussions »), and
descends onto the ledger, with sugar cane in the foreground (parallax), tracking across its pages.
"""
import json
import os
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import marker as MK
import compose  # noqa: F401  (the whole board's places)
from ta import route, chainer, write, side, over, big, under

CLIPS = (1, 2)
cue = make_cue(CLIPS)
C2 = cue(2, 'La')
BD.CW, BD.CH = 2800, 1900          # room for the large map and its words

POS = {'G01': (0, 0), 'G02': (2350, -700), 'M01': (3800, 600), 'G05': (3630, 730),
       'G03': (2600, 2500), 'G06': (3780, 2880)}
BD.LAYOUT.update(POS)

E = BD.Entry
ENTRIES = [
    E('G01', 'les mains liées', 0.4, scale=1.3, max_dur=3.6),
    E('G02', 'le globe', cue(1, 'monde') - 0.3, scale=0.95, max_dur=2.2),
    E('M01', "l'Atlantique", C2 + 0.5, scale=1.6, max_dur=2.0),
    E('G05', 'la caravelle', cue(2, 'conduire'), scale=0.42, max_dur=1.2),
    E('G03', 'le registre', cue(2, 'l’économie') + 0.5, scale=1.2, max_dur=1.8),
    E('G06', 'canne, tabac, coton', cue(2, 'l’économie') + 1.2, scale=0.6, max_dur=1.2),
]
ENTRIES[5].depth = 1.10            # the plants sit in the foreground

# the map's pins, in board coordinates (the image fills 2112 x 1408 at scale 1.6)
M01 = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'assets', 'M01.json')))
LIS, ELM, HIS = M01['pins']
mx, my = POS['M01']
P = lambda f: (mx + (f[0] - 0.5) * 2112, my + (f[1] - 0.5) * 1408)
pL, pE, pH = P(LIS), P(ELM), P(HIS)

t = lambda c, w, n=1: cue(c, w, n)
END = cue.total + 1.2
KEYS = [
    # 1. « l'esclavage… comme des biens… à travers le monde »: from one person to the world,
    #    a single slow pull back that ends wide, with the globe appearing far off
    (0.0, 250, -60, 1.00),
    (t(1, 'monde') + 0.6, 1100, -380, 0.55, 'drift'),
    # 2. « Mais un système se distingue… ampleur planétaire… traces durables »: to the globe,
    #    then a slow push in while it is described
    (t(1, 'Mais') + 1.8, 2520, -660, 0.86, 'go'),
    (C2 - 0.3, 2480, -680, 0.96, 'drift'),
    # 3. « La traite atlantique… XVe–XIXe… trois continents… 10 millions »: on to the map,
    #    landing on the whole map, then a slow push while the triangle and the number appear
    (C2 + 1.6, 3880, 420, 0.56, 'go'),
    (t(2, 'millions') + 1.2, 3900, 580, 0.59, 'drift'),
    # 4. « pour les conduire de force aux Amériques »: a slow pan west with the caravel
    (t(2, 'Amériques') + 1.0, 3640, 560, 0.63, 'drift'),
    # 5. « Ces répercussions… leurs descendants »: back to see everything drawn so far, then still
    (t(2, 'Ces') + 2.0, 1950, 330, 0.30, 'go'),
    (t(2, 'l’économie') - 0.2, 1960, 340, 0.30, 'drift'),
    # 6. « l'économie et l'histoire de vastes régions du monde »: down onto the ledger, a slow pan across it
    (t(2, 'l’économie') + 1.6, 2600, 2560, 0.78, 'go'),
    (END, 2760, 2550, 0.84, 'drift'),
]
BOARD = BD.Board(ENTRIES, end=END, cam=BD.Camera(KEYS))
for e in ENTRIES:                  # felt-tip marker colouring after the pen (code-drawn maps stay ink only)
    if e.code != 'M01':
        MK.colour(e, dur=1.6 if e.code in ('G05', 'G06') else 2.2)
G, chain = chainer(ENTRIES)

chain('G01', [(lambda at: side('des êtres humains', at, size=62, y=0.36), cue(1, 'humains')),
              (lambda at: side('comme des biens', at, size=84, y=0.54), cue(1, 'biens'))])
chain('G02', [(lambda at: side('ampleur', at, size=72, y=0.40, dur=0.8), cue(1, 'planetaire')),
              (lambda at: side('planétaire', at, size=72, y=0.56, dur=0.9), cue(1, 'planetaire'))])
chain('M01', [
    (lambda at: over('fin XVe – milieu XIXe siècle', at, size=72, dur=1.9), cue(2, 'XIXe')),
    (lambda at: route([LIS, ELM, HIS, LIS], at, 1.4), cue(2, 'trois')),
    (lambda at: write('3 continents', 56, 1.03, 0.45, at, frac='ink', anchor='l', dur=1.0), cue(2, 'trois')),
    (lambda at: big("+ de 10 millions d'Africains", at, size=84, dur=2.3), cue(2, 'millions')),
])
chain('G03', [(lambda at: under("l'économie et l'histoire", at, dur=1.9), cue(2, 'l’économie'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
