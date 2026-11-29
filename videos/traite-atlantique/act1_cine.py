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
ENTRIES[5].depth = 1.18            # the plants sit in the foreground

# the map's pins, in board coordinates (the image fills 2112 x 1408 at scale 1.6)
M01 = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'assets', 'M01.json')))
LIS, ELM, HIS = M01['pins']
mx, my = POS['M01']
P = lambda f: (mx + (f[0] - 0.5) * 2112, my + (f[1] - 0.5) * 1408)
pL, pE, pH = P(LIS), P(ELM), P(HIS)

t = lambda c, w, n=1: cue(c, w, n)
END = cue.total + 1.2
KEYS = [
    (0.0, 0, -120, 1.45, -1.2),                        # close on the hands as the pen starts
    (3.4, 250, -40, 0.95, -0.4),                       # « comme des biens »: the hands and the words
    (5.6, 420, -150, 0.78, 0.0),
    (t(1, 'monde') + 0.4, 1050, -430, 0.52, 0.0),       # wide: the hands, the globe appearing far off
    (t(1, 'Mais') + 0.2, 1150, -460, 0.50, 0.0),
    (t(1, 'distingue') + 0.6, 2420, -660, 0.86, 1.0),  # across to the globe
    (t(1, 'planetaire') + 0.8, 2560, -640, 0.88, 0.6), # with « ampleur planétaire » beside it
    (t(1, 'traces') + 0.3, 2450, -690, 1.1, 0.3),
    (C2 - 0.5, 2290, -815, 2.7, 0.0),                  # into the globe's Atlantic
    (C2 - 0.25, 2292, -815, 2.75, 0.0),
    (C2 + 0.9, 3620, 650, 1.25, -0.5),                 # out over the map's ocean
    (C2 + 2.6, 3800, 390, 0.56, 0.0),                  # the whole map, the dates above it
    (t(2, 'trois') + 0.6, 3900, 460, 0.76, 0.0),       # following the triangle
    (t(2, 'trois') + 1.6, 3530, 540, 0.80, 0.4),
    (t(2, 'millions') + 0.3, 3800, 760, 0.58, 0.0),    # the map with « + de 10 millions »
    (t(2, 'conduire') + 0.2, 3800, 740, 0.70, 0.0),
    (t(2, 'Amériques') + 0.8, 3450, 660, 0.86, -0.4),  # with the caravel, towards the Americas
    (t(2, 'Ces') + 1.6, 1950, 300, 0.30, 0.0),         # far back: everything drawn so far
    (t(2, 'descendants') + 0.4, 2000, 350, 0.29, 0.0),
    (t(2, 'l’économie') + 1.3, 2600, 2560, 0.74, 0.0), # down onto the ledger
    (END - 0.5, 2780, 2540, 0.88, -0.6),               # tracking across its pages
    (END, 2790, 2540, 0.885, -0.6),
]
BOARD = BD.Board(ENTRIES, end=END, cam=BD.Camera(KEYS))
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
