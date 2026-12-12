"""Acte 5 : Les kamuy et la fête de l'ours. Narration clips 37-45. Paintings soak in, words are
written with the nib in cursive. The act opens at rest on act 4's last painting (the hearth).

 37. « animistes… les kamuy… arbres, rivières, animaux, outils »: right, level, the forest river
     with the owl, the fox, the boat and the inau; « kamuy »;
 38. « Le foyer… Ape-kamuy, l'esprit du feu »: back left to the hearth, a push to the fire;
     « Ape-kamuy » written on the board over the hearth painting;
 39. « …les latrines… Rukor-kamuy »: right past the river to the small hut; « Rukor-kamuy »;
 40. « Kim-un-kamuy, le dieu des montagnes et des ours »: right, level, the bear on the ridge;
 41. « iomante… un ourson… choyé pendant deux ans »: down to the cub in its log cage;
     « iomante », then « deux ans »;
 42. « …sacrifié… son esprit regagne les cieux »: left, level, the ceremony among the inau posts;
 43-44. « en symbiose… en harmonie avec la nature »: a slow pull back over the five paintings;
 45. « …on les réprimandait »: down left to the elder scolding the inau beside the capsized boat.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1
import act2
import act3
import act4
from ta import chainer
from soak import nib as write             # words written with a dip pen, in cursive (the user)

CLIPS = tuple(range(37, 46))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {'G25': (32850, -600), 'G26': (34650, -600), 'G27': (36450, -600), 'G28': (36450, 700),
       'G29': (34650, 700), 'G30': (32850, 700)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    SK.soak(E('G25', 'les kamuy de la forêt', t(37, 'Les') + 1.8, scale=1.0), dur=2.4),
    SK.soak(E('G26', 'la hutte des latrines', t(39, 'Même') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G27', "l'ours sur la crête", t(40, 'L’esprit') + 0.9, scale=1.0), dur=2.2),
    SK.soak(E('G28', "l'ourson dans sa cage", t(41, 'Les') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G29', "l'iomante", t(42, 'Au') + 1.0, scale=1.0), dur=2.4),
    SK.soak(E('G30', "l'inau réprimandé", t(45, 'Lorsque') + 1.0, scale=1.0), dur=2.2),
]
END = cue.total + 1.2

G24 = act4.POS['G24']
WIDE = (34650, 50)
KEYS = [
    # opens at rest on the hearth, where act 4 ended
    (0.0, G24[0], G24[1] + 40, ZF * 1.10),
    (0.6, G24[0], G24[1] + 40, ZF * 1.10, 'drift'),
    # 37. right, level, the forest river; a slow pan toward the owl
    (t(37, 'Les') + 2.3, 32850, -600, ZF, 'go'),
    (t(38, 'La') - 0.1, 32800, -620, ZF * 1.05, 'drift'),
    # 38. back to the hearth, a push to the fire
    (t(38, 'La') + 1.5, G24[0], G24[1], ZF, 'go'),
    (t(39, 'Même') - 0.1, G24[0], G24[1] + 50, ZF * 1.12, 'drift'),
    # 39. right past the river to the hut
    (t(39, 'Même') + 1.6, 34650, -600, ZF, 'go'),
    (t(40, 'L’esprit') - 0.1, 34660, -610, ZF * 1.04, 'drift'),
    # 40. right, level, the bear on the ridge, a push up to it
    (t(40, 'L’esprit') + 1.4, 36450, -600, ZF, 'go'),
    (t(41, 'Les') - 0.1, 36380, -660, ZF * 1.08, 'drift'),
    # 41. down to the cub in its cage
    (t(41, 'Les') + 1.5, 36450, 700, ZF, 'go'),
    (t(42, 'Au') - 0.1, 36500, 700, ZF * 1.05, 'drift'),
    # 42. left, level, the ceremony
    (t(42, 'Au') + 1.5, 34650, 700, ZF, 'go'),
    (t(43, 'Les') - 0.1, 34650, 680, ZF * 1.06, 'drift'),
    # 43-44. a slow pull back over the five paintings
    (t(44, 'A') + 1.0, WIDE[0], WIDE[1], 0.40, 'go'),
    (t(45, 'Lorsque') - 0.1, WIDE[0], WIDE[1], 0.38, 'drift'),
    # 45. down left to the elder and the inau, a slow push
    (t(45, 'Lorsque') + 1.5, 32850, 700, ZF, 'go'),
    (END, 32900, 690, ZF * 1.06, 'drift'),
]
MARKS = [SK.NibMark('Ape-kamuy', 70, 'G24', 0.50, 0.88, t(38, 'd’Ape'))]
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES,
                 end=END, cam=BD.Camera(KEYS), marks=MARKS)
G, chain = chainer(ENTRIES)

chain('G25', [(lambda at: write('kamuy', 88, 0.52, 0.16, at, frac='box'), t(37, 'kamuy,'))])
chain('G26', [(lambda at: write('Rukor-kamuy', 66, 0.78, 0.14, at, frac='box'), t(39, 'Rukor'))])
chain('G27', [(lambda at: write('Kim-un-kamuy', 66, 0.72, 0.12, at, frac='box'), t(40, 'Kim'))])
chain('G28', [(lambda at: write('iomante', 70, 0.62, 0.07, at, frac='box'), t(41, 'iomante.')),
              (lambda at: write('deux ans', 60, 0.88, 0.07, at, frac='box'), t(41, 'deux'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
