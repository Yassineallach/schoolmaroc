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
from ta import chainer, write, over, under, route

CLIPS = (1, 2, 3, 4, 5)
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700

POS = {'G01': (0, 0), 'M01': (1950, -620), 'G02': (2050, 880), 'G03': (3900, 80)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    SK.soak(E('G01', 'un ancien dans la foule', 0.0, scale=1.35), dur=3.2),     # the hook
    SK.soak(E('M01', 'le Japon', t(3, 'Dans') + 1.0, scale=1.05), dur=2.2),
    SK.soak(E('G02', 'le peintre d’Edo', t(4, 'En') + 1.4, scale=1.05), dur=2.4),
    SK.soak(E('G03', 'les guerriers au chashi', t(5, 'Durant') + 1.0, scale=1.05), dur=2.4),
]
END = cue.total + 1.2              # silence before the next act

KEYS = [
    # 1. the crowd, wide, the paint soaking in; a very slow push
    (0.0, 0, 60, 0.86),
    (t(2, 'Pourtant'), 0, 40, 0.90, 'drift'),
    # 2. « Pourtant »: one slow push onto the elder, the only one standing still
    (t(2, 'peuples') + 0.4, 0, -250, 1.45, 'go'),
    (t(3, 'Dans') - 0.1, 0, -265, 1.52, 'drift'),
    # 3. up and right to the map (« du Japon »), a push toward Hokkaido as the route climbs
    (t(3, 'Dans') + 1.5, 1950, -620, 0.92, 'go'),
    (t(4, 'En') + 0.5, 2010, -680, 0.98, 'drift'),
    # 4. straight down to the painter, a pan from him to the figure on his scroll
    (t(4, 'En') + 2.0, 1900, 900, 0.96, 'go'),
    (t(5, 'Durant') - 0.1, 2180, 860, 1.00, 'drift'),
    # 5. right, level: the warriors behind their palisade; a slow push to the old man
    (t(5, 'Durant') + 1.5, 3900, 100, 0.94, 'go'),
    (END, 4040, 150, 0.97, 'drift'),
]
BOARD = BD.Board(ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

MAP = json.load(open(asset('M01.json')))
H_, K_ = MAP['Hakodate'], MAP['Kyushu']
chain('G01', [(lambda at: write('Aïnous', 92, 0.50, 0.165, at, frac='box'), t(2, 'Aïnous'))])
chain('M01', [(lambda at: write('Hokkaido', 60, MAP['Hokkaido'][0] + 0.075, MAP['Hokkaido'][1] - 0.03, at, frac='box', anchor='l'), t(3, 'Dans') + 3.3),
              (lambda at: route([(K_[0] + 0.01, K_[1]), (0.47, 0.60), (0.56, 0.47), (MAP['Hokkaido'][0] - 0.05, MAP['Hokkaido'][1] + 0.03)], at, dur=1.5, arrow=True), t(3, 'lutte') + 0.3),
              (lambda at: write('l’expansion japonaise', 60, 0.70, 0.86, at, frac='box', dur=1.0), t(3, 'japonaise'))])
chain('G02', [(lambda at: over('« barbares velus »', at, size=78), t(4, 'velu'))])
chain('G03', [(lambda at: under('Tokugawa · Meiji', at, size=72), t(5, 'Meiji'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
