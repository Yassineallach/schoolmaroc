"""Acte 5 : Les kamuy et la fête de l'ours. Narration clips 37-45. Paintings soak in, words are
written with the nib in cursive. The act opens at rest on act 4's last painting (the hearth). The
camera keys follow the Anunnaki act 1: the camera moves right through the act, up or down only on a
word that gives it a reason, each sentence an eased travel then one slow pan or push; no pull-back.

 37. « animistes… la nature habitée… les kamuy »: straight up to the forest river (owl, fox, boat,
     inau), a pan from the owl to the inau; « kamuy »;
 38. « Le foyer… Ape-kamuy »: straight back down into the house, a push to the fire; « Ape-kamuy »;
 39. « …les latrines… Rukor-kamuy »: down and right, the small hut; « Rukor-kamuy »;
 40. « Kim-un-kamuy… des montagnes et des ours »: up and right to the bear on the ridge;
 41. « iomante… un ourson… deux ans »: down and right, the cub in its log cage;
     « iomante », then « deux ans »;
 42. « …sacrifié… son esprit regagne les cieux »: up and right, the ceremony among the inau posts;
 43-44. « en symbiose… en harmonie avec la nature »: a slow pan across the ceremony;
 45. « …on les réprimandait »: down and right to the elder scolding the inau beside the capsized boat.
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
from ta import chainer, fit
from soak import nib as write             # words written with a dip pen, in cursive (the user)

CLIPS = tuple(range(37, 46))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

# One spread composed by hand, as in the Anunnaki act 1: the camera moves right through the act and
# goes up or down only on a word that gives it a reason (the user: « use the camera keys you used in Anunnaki »).
POS = {'G25': (31150, -1900), 'G26': (32950, 700), 'G27': (34750, -600), 'G28': (36550, 700),
       'G29': (38350, -600), 'G30': (40150, 700)}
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
KEYS = [
    # Each sentence: an eased travel on its first word, then one slow pan or push while it is spoken.
    # opens at rest on the hearth, where act 4 ended
    (0.0, G24[0], G24[1] + 40, ZF * 1.10),
    (0.6, G24[0], G24[1] + 40, ZF * 1.10, 'drift'),
    # 37. « la nature habitée… »: straight up out of the house to the forest river, a pan from the owl to the inau
    (t(37, 'Les') + 2.3, 31000, -1940, ZF, 'go'),
    (t(38, 'La') - 0.2, 31300, -1920, ZF * 1.04, 'drift'),
    # 38. « Le foyer… Ape-kamuy »: straight back down into the house, a push to the fire
    (t(38, 'La') + 1.4, G24[0], G24[1] - 40, ZF, 'go'),
    (t(39, 'Même') - 0.2, G24[0], G24[1] + 40, ZF * 1.06, 'drift'),
    # 39. « Même les latrines »: down and right to the hut at the kotan's edge, a pan toward its post
    (t(39, 'Même') + 1.4, 32850, 660, ZF, 'go'),
    (t(40, 'L’esprit') - 0.2, 33100, 670, ZF * 1.04, 'drift'),
    # 40. « des montagnes »: up and right to the bear on the ridge, a push toward it
    (t(40, 'L’esprit') + 1.4, 34800, -640, ZF, 'go'),
    (t(41, 'Les') - 0.2, 34610, -680, ZF * 1.06, 'drift'),
    # 41. « on capturait un ourson »: down and right to the cub in its cage; a pan from the elders to the cage
    (t(41, 'Les') + 1.5, 36400, 660, ZF, 'go'),
    (t(42, 'Au') - 0.2, 36730, 660, ZF * 1.04, 'drift'),
    # 42. « …regagner les cieux »: up and right to the ceremony among the inau posts, a push to the cub on its rope
    (t(42, 'Au') + 1.4, 38300, -640, ZF, 'go'),
    (t(43, 'Les') - 0.2, 38300, -600, ZF * 1.04, 'drift'),
    # 43-44. « en symbiose… en harmonie »: a slow pan right across the ceremony to the women, no pull-back
    (t(45, 'Lorsque') - 0.2, 38570, -610, ZF * 1.07, 'drift'),
    # 45. « un accident »: down and right to the capsized boat, a pan to the elder scolding the inau
    (t(45, 'Lorsque') + 1.5, 40000, 720, ZF, 'go'),
    (END, 40250, 710, ZF * 1.05, 'drift'),
]
MARKS = [SK.NibMark('Ape-kamuy', 70, 'G24', 0.50, 0.88, t(38, 'd’Ape'))]
KEYS = fit(KEYS)                          # each painting stays in the frame while the camera rests on it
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
