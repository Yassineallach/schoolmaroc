"""Acte 7 : Ezo, et une guerre contre les Mongols. Narration clips 59-68. Paintings soak in, words
are written with the nib in cursive. Camera keys as in the Anunnaki act 1 (the user): two rows,
rightward, up or down only on a word that gives a reason; no pull-back. Opens at rest on act 6's
last painting (the early samurai).

 59-60. « …brumeuses îles du bout du monde… Ezo, les îles barbares »: up to the misty coast seen from
     the boat; « Ezo », « îles barbares »;
 61. « Le shogunat de Kamakura… colonie pénitentiaire »: down to the exiles on the beach; « Kamakura »;
 62. « …le clan Andō… échanges commerciaux »: right, level, the trade on the beach; « Andō »;
 63-64. « …Sakhaline… les Nivkhes… la dynastie Yuan en 1263 »: up (north) to the map, the ink
     trickles up Sakhalin; « Nivkhes », « Yuan · 1263 »;
 65. « Kubilai Khan… les forêts de Sibérie »: down to the warriors in the snowy forest; « Kubilai Khan »;
 66-67. « plus de quarante ans… se sont rendus »: the same forest, a slow push; « plus de 40 ans »;
 68. « …en 1308… tributaires du Grand Khan »: up and right to the tribute of furs; « 1308 ».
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
from ta import chainer
from soak import nib as write
from soak import trickle as route

CLIPS = tuple(range(59, 69))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {'G37': (54550, -600), 'G38': (56350, 700), 'G39': (58150, 700), 'M05': (59950, -600),
       'G40': (61750, 700), 'G41': (63550, -600)}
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
    (0.0, L6[1], L6[2], L6[3]),
    (0.6, L6[1], L6[2], L6[3], 'drift'),
    # 59-60. up and right to the misty coast, a slow push toward the shore
    (t(59, 'Honshu') + 2.3, 54550, -600, ZF, 'go'),
    (t(60, 'Ils') - 0.2, 54680, -640, ZF * 1.05, 'drift'),
    (t(61, 'Le') - 0.2, 54740, -650, ZF * 1.08, 'drift'),
    # 61. down and right to the beach, a pan from the exiles to the boat
    (t(61, 'Le') + 1.5, 56280, 680, ZF, 'go'),
    (t(62, 'Il') - 0.2, 56520, 680, ZF * 1.04, 'drift'),
    # 62. right, level, the trade, a pan from the chest to the furs
    (t(62, 'Il') + 1.4, 58080, 690, ZF, 'go'),
    (t(63, 'Laissés') - 0.2, 58320, 690, ZF * 1.04, 'drift'),
    # 63-64. « Sakhaline »: up (north) and right to the map, a push to the island
    (t(63, 'Laissés') + 1.5, 59950, -600, ZF, 'go'),
    (t(64, 'Leurs') - 0.1, 59950, -620, ZF * 1.03, 'drift'),
    (t(65, 'Ainsi,') - 0.2, 60000, -690, ZF * 1.10, 'drift'),
    # 65. « les forêts de Sibérie »: down and right into the snowy forest, a pan to the column
    (t(65, 'Ainsi,') + 1.5, 61700, 680, ZF, 'go'),
    (t(66, 'Pendant') - 0.2, 61900, 680, ZF * 1.04, 'drift'),
    # 66-67. the same forest, held, a slow push
    (t(68, 'C’est') - 0.2, 62000, 700, ZF * 1.08, 'drift'),
    # 68. up and right to the tribute, a pan to the officer
    (t(68, 'C’est') + 1.4, 63480, -620, ZF, 'go'),
    (END, 63600, -610, ZF * 1.04, 'drift'),
]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES,
                 end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

M5 = json.load(open(asset('M05.json')))
chain('G37', [(lambda at: write('Ezo', 96, 0.24, 0.11, at, frac='box'), t(60, 'Ezo')),
              (lambda at: write('« îles barbares »', 60, 0.24, 0.21, at, frac='box'), t(60, 'barbares') - 0.3)])
chain('G38', [(lambda at: write('Kamakura', 80, 0.62, 0.09, at, frac='box'), t(61, 'Kamakura,'))])
chain('G39', [(lambda at: write('Andō', 90, 0.36, 0.09, at, frac='box'), t(62, 'Andō,'))])
chain('M05', [(lambda at: route([(M5['SakhalinS'][0] + 0.004, M5['SakhalinS'][1]), (M5['SakhalinS'][0] + 0.01, M5['SakhalinS'][1] - 0.12),
                                 (M5['SakhalinN'][0], M5['SakhalinN'][1] + 0.06)], at, dur=1.4, arrow=True), t(64, 's’avancer')),
              (lambda at: write('Nivkhes', 70, M5['SakhalinN'][0] + 0.06, M5['SakhalinN'][1] - 0.02, at, frac='box', anchor='l'), t(64, 'Nivkhes,')),
              (lambda at: write('Yuan · 1263', 60, M5['SakhalinN'][0] + 0.06, M5['SakhalinN'][1] + 0.08, at, frac='box', anchor='l'), t(64, 'Yuan'))])
chain('G40', [(lambda at: write('Kubilai Khan', 70, 0.70, 0.07, at, frac='box'), t(65, 'Kubilai')),
              (lambda at: write('plus de 40 ans', 62, 0.70, 0.16, at, frac='box'), t(66, 'quarante'))])
chain('G41', [(lambda at: write('1308', 96, 0.24, 0.11, at, frac='box'), t(68, 'mille'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
