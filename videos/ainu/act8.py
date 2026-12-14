"""Acte 8 : Le commerce, puis les forts. Narration clips 69-77. Paintings soak in, words are written
with the nib in cursive. Every painting matches the narration it sits under, none held for a long
stretch (the user). The camera follows acts 3, 4, 6 and 7: a meander on two rows, each painting
straight above or below its neighbour, level steps between, always moving right; no pull-back.
Each painting stays whole in the frame while the camera rests on it (fit).

 69. « Sakhaline… domination Yuan… ne pouvaient plus migrer vers le nord »: right, level, the map;
     the ink trickles north from Hokkaido and stops at the strait; « Yuan »;
 70. « …échanges avec le Yamato, au sud »: straight up to the boats loaded with furs heading south;
 71. « …métal, armes, bols laqués, riz »: right, level, the Aïnou home with the Japanese goods;
 72. « …les Andō s'enrichissaient… plumes de faucon, foie d'ours, poisson séché »: straight down to the storehouse;
 73. « …comptoirs fortifiés… Ainu Mosir… colonisé »: right, level, the fort above the sea; « Ainu Mosir »;
 74. « …d'un mauvais œil ces étrangers »: straight up to the men watching from the forest;
 75. « Entre 1456 et 1536… au moins neuf fois »: right, level, the attack on the gate; « 1456–1536 », « au moins 9 conflits »;
 76 (to « exploités »). « …vaillante résistance »: straight down to the warriors holding the river;
 76-77. « …sur un pied d'égalité. Cela ne devait pas durer. »: right, level, chief and samurai face to face.
"""
import sys
import json
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1
import act2
import act3
import act4
import act5
import act6
import act7
from ta import chainer, fit
from soak import nib as write
from soak import trickle as route

CLIPS = tuple(range(69, 78))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {'M10': (54650, 700), 'G42': (54550, -600), 'G43': (56350, -600), 'G44': (56450, 700),
       'G45': (58250, 700), 'G46': (58150, -600), 'G47': (59950, -600), 'G48': (60050, 700),
       'G49': (61850, 700)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    SK.soak(E('M10', 'Sakhaline sous les Yuan', t(69, 'Sakhaline') + 1.8, scale=1.0), dur=2.2),
    SK.soak(E('G42', 'le commerce vers le sud', t(70, 'Leurs') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G43', 'les objets japonais', t(71, 'Au') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G44', 'la richesse des Andō', t(72, 'À') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G45', 'un comptoir fortifié', t(73, 'Ceux') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G46', 'les étrangers à la porte', t(74, 'Si') + 0.9, scale=1.0), dur=2.0),
    SK.soak(E('G47', "l'assaut de la porte", t(75, 'Entre') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G48', 'la résistance', t(76, 'Les') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G49', "sur un pied d'égalité", t(76, 'Elle') + 0.6, scale=1.0), dur=2.0),
]
END = cue.total + 1.2

L7 = act7.KEYS[-1]
KEYS = [
    (0.0, L7[1], L7[2], L7[3]),
    (0.6, L7[1], L7[2], L7[3], 'drift'),
    # 69. right, level, the map; a push north as the trickle stops at the strait
    (t(69, 'Sakhaline') + 2.3, 54650, 700, ZF, 'go'),
    (t(70, 'Leurs') - 0.2, 54650, 660, ZF * 1.08, 'drift'),
    # 70. straight up to the boats, a pan with them
    (t(70, 'Leurs') + 1.4, 54480, -600, ZF, 'go'),
    (t(71, 'Au') - 0.2, 54620, -600, ZF * 1.04, 'drift'),
    # 71. right, level, the Aïnou home, a pan from the couple to the goods
    (t(71, 'Au') + 1.4, 56280, -600, ZF, 'go'),
    (t(72, 'À') - 0.2, 56420, -600, ZF * 1.04, 'drift'),
    # 72. straight down to the storehouse, a push to the goods
    (t(72, 'À') + 1.4, 56450, 700, ZF, 'go'),
    (t(73, 'Ceux') - 0.2, 56450, 730, ZF * 1.05, 'drift'),
    # 73. right, level, the fort above the sea, a slow push
    (t(73, 'Ceux') + 1.4, 58250, 700, ZF, 'go'),
    (t(74, 'Si') - 0.2, 58250, 690, ZF * 1.05, 'drift'),
    # 74. straight up to the men watching, a pan toward the fort
    (t(74, 'Si') + 1.3, 58100, -600, ZF, 'go'),
    (t(75, 'Entre') - 0.2, 58220, -600, ZF * 1.04, 'drift'),
    # 75. right, level, the attack on the gate, a pan with the warriors
    (t(75, 'Entre') + 1.4, 59880, -600, ZF, 'go'),
    (t(76, 'Les') - 0.2, 60020, -600, ZF * 1.04, 'drift'),
    # 76. straight down to the river, a push to the chief
    (t(76, 'Les') + 1.4, 60050, 700, ZF, 'go'),
    (t(76, 'Elle') - 0.1, 59990, 700, ZF * 1.05, 'drift'),
    # 76-77. right, level, chief and samurai face to face, a slow push
    (t(76, 'Elle') + 1.3, 61850, 700, ZF, 'go'),
    (END, 61850, 710, ZF * 1.05, 'drift'),
]
KEYS = fit(KEYS)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES
                 + act6.ENTRIES + act7.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

M = json.load(open(asset('M10.json')))
chain('M10', [(lambda at: write('Yuan', 80, M['Sakhalin'][0] + 0.06, M['Sakhalin'][1], at, frac='box', anchor='l'), t(69, 'Yuan,')),
              (lambda at: route([(M['Ishikari'][0] + 0.01, M['Ishikari'][1] - 0.02), (M['Soya'][0] + 0.005, M['Soya'][1]),
                                 (M['Strait'][0] + 0.004, M['Strait'][1] + 0.005)], at, dur=1.3, arrow=False), t(69, 'migrer') - 0.4),
              (lambda at: route([(M['Strait'][0] - 0.03, M['Strait'][1] - 0.012), (M['Strait'][0] + 0.035, M['Strait'][1] - 0.012)],
                                at, dur=0.4, arrow=False), t(69, 'nord') + 0.1)])
chain('G45', [(lambda at: write('Ainu Mosir', 80, 0.50, 0.12, at, frac='box'), t(73, 'Mosir'))])
chain('G47', [(lambda at: write('1456–1536', 80, 0.25, 0.11, at, frac='box'), t(75, 'mille')),
              (lambda at: write('au moins 9 conflits', 60, 0.25, 0.21, at, frac='box'), t(75, 'neuf'))])
chain('G49', [(lambda at: write('sur un pied d’égalité', 66, 0.50, 0.12, at, frac='box'), t(76, 'pied'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
