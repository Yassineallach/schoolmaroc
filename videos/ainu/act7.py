"""Acte 7 : Ezo, et une guerre contre les Mongols. Narration clips 59-68. Paintings soak in, words
are written with the nib in cursive. The camera follows acts 3 and 4: a meander on two rows, always
moving right; no pull-back. Opens at rest on act 6's last painting (the early samurai).

 59-60. « …brumeuses îles… Ezo, les îles barbares »: right, level, the misty coast seen from the
     boat; « Ezo », « îles barbares »;
 61. « Le shogunat de Kamakura… colonie pénitentiaire »: straight down to the exiles; « Kamakura »;
 62. « …le clan Andō… échanges commerciaux »: right, level, the trade on the beach; « Andō »;
 63-64. « …Sakhaline… les Nivkhes… la dynastie Yuan en 1263 »: straight up to the map, the ink
     trickles up Sakhalin; « Nivkhes », « Yuan · 1263 »;
 65-67. « Kubilai Khan… plus de quarante ans… se sont rendus »: right, level, the snowy forest;
     « Kubilai Khan », « plus de 40 ans »;
 68. « …en 1308… tributaires du Grand Khan »: straight down to the tribute of furs; « 1308 ».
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
from ta import chainer, fit
from soak import nib as write
from soak import trickle as route

CLIPS = tuple(range(59, 69))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {'G37': (49150, -600), 'G38': (49250, 700), 'G39': (51050, 700), 'M05': (50950, -600),
       'G40': (52750, -600), 'G41': (52850, 700)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    SK.soak(E('G37', 'les îles brumeuses', t(59, 'Honshu') + 1.8, scale=1.0), dur=2.6),
    SK.soak(E('G38', 'les exilés', t(61, 'Le') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G39', 'le commerce avec les Andō', t(62, 'Il') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('M05', 'Sakhaline', t(63, 'Laissés') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G40', 'contre les Mongols', t(65, 'Ainsi,') + 1.0, scale=1.0), dur=2.4),
    SK.soak(E('G41', 'le tribut de fourrures', t(68, 'C’est') + 0.9, scale=1.0), dur=2.2),
]
END = cue.total + 1.2

L6 = act6.KEYS[-1]
KEYS = [
    # The meander of acts 3 and 4 (see act 6).
    (0.0, L6[1], L6[2], L6[3]),
    (0.6, L6[1], L6[2], L6[3], 'drift'),
    # 59-60. right, level, the misty coast, a slow push toward the shore
    (t(59, 'Honshu') + 2.3, 49150, -600, ZF, 'go'),
    (t(60, 'Ils') - 0.2, 49180, -640, ZF * 1.05, 'drift'),
    (t(61, 'Le') - 0.2, 49200, -650, ZF * 1.08, 'drift'),
    # 61. straight down to the exiles on the beach, a pan toward the boat
    (t(61, 'Le') + 1.5, 49200, 680, ZF, 'go'),
    (t(62, 'Il') - 0.2, 49320, 680, ZF * 1.04, 'drift'),
    # 62. right, level, the trade, a pan from the chest to the furs
    (t(62, 'Il') + 1.4, 50980, 690, ZF, 'go'),
    (t(63, 'Laissés') - 0.2, 51150, 690, ZF * 1.04, 'drift'),
    # 63-64. straight up to the map, a push to Sakhalin
    (t(63, 'Laissés') + 1.5, 50950, -600, ZF, 'go'),
    (t(64, 'Leurs') - 0.1, 50950, -620, ZF * 1.03, 'drift'),
    (t(65, 'Ainsi,') - 0.2, 51000, -690, ZF * 1.10, 'drift'),
    # 65-67. right, level, into the snowy forest, a pan to the column, then a slow push, held
    (t(65, 'Ainsi,') + 1.5, 52700, -620, ZF, 'go'),
    (t(66, 'Pendant') - 0.2, 52880, -620, ZF * 1.04, 'drift'),
    (t(68, 'C’est') - 0.2, 52960, -600, ZF * 1.08, 'drift'),
    # 68. straight down to the tribute of furs, a pan to the officer
    (t(68, 'C’est') + 1.4, 52780, 680, ZF, 'go'),
    (END, 52900, 690, ZF * 1.04, 'drift'),
]
KEYS = fit(KEYS)                          # each painting stays in the frame while the camera rests on it
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES,
                 end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

M5 = json.load(open(asset('M05.json')))
chain('G37', [(lambda at: write('Ezo', 96, 0.30, 0.11, at, frac='box'), t(60, 'Ezo')),
              (lambda at: write('« îles barbares »', 60, 0.30, 0.21, at, frac='box'), t(60, 'barbares') - 0.3)])
chain('G38', [(lambda at: write('Kamakura', 80, 0.62, 0.09, at, frac='box'), t(61, 'Kamakura,'))])
chain('G39', [(lambda at: write('Andō', 90, 0.36, 0.09, at, frac='box'), t(62, 'Andō,'))])
chain('M05', [(lambda at: route([(M5['SakhalinS'][0] + 0.004, M5['SakhalinS'][1]), (M5['SakhalinS'][0] + 0.01, M5['SakhalinS'][1] - 0.12),
                                 (M5['SakhalinN'][0], M5['SakhalinN'][1] + 0.06)], at, dur=1.4, arrow=True), t(64, 's’avancer')),
              (lambda at: write('Nivkhes', 70, M5['SakhalinN'][0] + 0.06, M5['SakhalinN'][1] - 0.02, at, frac='box', anchor='l'), t(64, 'Nivkhes,')),
              (lambda at: write('Yuan · 1263', 60, M5['SakhalinN'][0] + 0.06, M5['SakhalinN'][1] + 0.08, at, frac='box', anchor='l'), t(64, 'Yuan'))])
chain('G40', [(lambda at: write('Kubilai Khan', 70, 0.70, 0.10, at, frac='box'), t(65, 'Kubilai')),
              (lambda at: write('plus de 40 ans', 62, 0.70, 0.19, at, frac='box'), t(66, 'quarante'))])
chain('G41', [(lambda at: write('1308', 96, 0.24, 0.11, at, frac='box'), t(68, 'mille'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
