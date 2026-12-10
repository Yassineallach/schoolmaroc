"""Acte 1 : Le peuple oublié du Japon. Narration clips 1-5. Directed camera, one spread, no pen: every
painting soaks into the parchment (soak.py, the user: « Don't use drawing effect »).

  1. « Le Japon moderne… monoethniques… »: the crowd soaks in, the camera holds wide on it;
  2. « Pourtant… les Aïnous… d'Hokkaido »: one slow push to the elder standing still in the crowd,
     « Aïnous » written above his head;
  3. « …ces autochtones oubliés du Japon… l'expansion japonaise »: up and right to the map, the route
     of the expansion climbing from Kyushu to Hokkaido;
  4. « …traités de « barbares velus » »: down to the Edo painter, a pan from him to his scroll;
  5. « …Tokugawa et Meiji les ont soumis… farouche résistance »: right to the warriors at the palisade.
"""
import json
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
from ta import chainer
from soak import trickle as route
from soak import write                       # words soak in like the paintings, no pen

CLIPS = (1, 2, 3, 4, 5)
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700

POS = {'G01': (0, 0), 'M01': (1800, -620), 'G02': (1950, 640), 'G03': (3750, 0)}
ZF = 1080 / 880                    # the user: « as full screen as possible »: a painting fills the frame's height
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    SK.soak(E('G01', 'un ancien dans la foule', 0.0, scale=1.0), dur=3.2),     # the hook
    SK.soak(E('M01', 'le Japon', t(3, 'Dans') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G02', 'le peintre d’Edo', t(4, 'En') + 1.4, scale=1.0), dur=2.4),
    SK.soak(E('G03', 'les guerriers au chashi', t(5, 'Durant') + 1.0, scale=1.0), dur=2.4),
]
END = cue.total + 1.2              # silence before the next act

KEYS = [
    # 1. the crowd fills the frame, the paint soaking in; a very slow push
    (0.0, 0, 0, ZF),
    (t(2, 'Pourtant'), 0, -20, ZF * 1.04, 'drift'),
    # 2. « Pourtant »: one slow push onto the elder, the only one standing still
    (t(2, 'peuples') + 0.4, 0, -200, 2.0, 'go'),
    (t(3, 'Dans') - 0.1, 0, -210, 2.08, 'drift'),
    # 3. up and right to the map (« du Japon »), a push toward Hokkaido as the route climbs
    (t(3, 'Dans') + 1.5, 1800, -620, ZF, 'go'),
    (t(4, 'En') + 0.5, 1830, -650, ZF * 1.06, 'drift'),
    # 4. straight down to the painter, a pan from him to the figure on his scroll
    (t(4, 'En') + 2.0, 1930, 640, ZF, 'go'),
    (t(5, 'Durant') - 0.1, 2010, 630, ZF * 1.06, 'drift'),
    # 5. right, level: the warriors behind their palisade; a slow push to the old man
    (t(5, 'Durant') + 1.5, 3750, 0, ZF, 'go'),
    (END, 3800, -20, ZF * 1.06, 'drift'),
]
BOARD = BD.Board(ENTRIES, end=END, cam=BD.Camera(KEYS))
import flow
flow.link(BOARD, KEYS)                     # the user: each scene melts, runs to the next and splashes
G, chain = chainer(ENTRIES)

MAP = json.load(open(asset('M01.json')))
H_, K_ = MAP['Hakodate'], MAP['Kyushu']
chain('G01', [(lambda at: write('Aïnous', 92, 0.50, 0.165, at, frac='box'), t(2, 'Aïnous'))])
chain('M01', [(lambda at: write('Hokkaido', 60, MAP['Hokkaido'][0] + 0.075, MAP['Hokkaido'][1] - 0.03, at, frac='box', anchor='l'), t(3, 'Dans') + 3.3),
              (lambda at: route([(K_[0] + 0.01, K_[1]), (0.47, 0.60), (0.56, 0.47), (MAP['Hokkaido'][0] - 0.05, MAP['Hokkaido'][1] + 0.03)], at, dur=1.5, arrow=True), t(3, 'lutte') + 0.3),
              (lambda at: write('l’expansion japonaise', 60, 0.72, 0.80, at, frac='box'), t(3, 'japonaise'))])
chain('G02', [(lambda at: write('« barbares velus »', 74, 0.27, 0.16, at, frac='box'), t(4, 'velu'))])
chain('G03', [(lambda at: write('Tokugawa · Meiji', 72, 0.33, 0.14, at, frac='box'), t(5, 'Meiji'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
