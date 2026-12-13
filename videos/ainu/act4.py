"""Acte 4 : Écorce, tatouages et chaume. Narration clips 25-36. Paintings soak in, words are written
with the nib in cursive; paintings fill the frame's height. The act opens at rest on act 3's last
painting (the drying rack).

 25-27. « Les vêtements… attus… écorce d'orme… des mois »: up and right to the woman stripping the
     bark and weaving it; « attus », then « écorce d'orme »;
 28. « …peau de cerf et de saumon… coiffe »: straight down to the boots and the crown;
 29. « Les vêtements de cérémonie… protéger… des esprits hostiles »: right, level, the robe and its
     patterns, a push up the back panel; « protéger des esprits »;
 30-31. « …tatouages autour de la bouche… rite de passage… cendre »: up to the two women; « rite de passage »;
 32. « Les hommes portaient une longue barbe »: right, level, the old man's profile, held still;
 33. « …petits villages au bord des rivières »: down to the kotan on the river bend;
 34. « …charpente… chaume d'herbe impérata »: right, level, the half-thatched house; « chaume »;
 35-36. « …un foyer en contrebas… chacun sa place »: up to the family around the hearth, a slow push.
"""
import sys
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1
import act2
import act3
from ta import chainer, fit
from soak import nib as write             # words written with a dip pen, in cursive (the user)

CLIPS = tuple(range(25, 37))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {'G17': (25650, -600), 'G18': (25750, 700), 'G19': (27550, 700), 'G20': (27450, -600),
       'G21': (29250, -600), 'G22': (29350, 700), 'G23': (31150, 700), 'G24': (31050, -600)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
ENTRIES = [
    SK.soak(E('G17', "l'écorce devient tissu", t(25, 'Les') + 1.8, scale=1.0), dur=2.4),
    SK.soak(E('G18', 'bottes en peau de saumon, coiffe', t(28, 'Les') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G19', 'la robe de cérémonie', t(29, 'Les') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G20', 'le tatouage des lèvres', t(30, 'Les') + 1.0, scale=1.0), dur=2.4),
    SK.soak(E('G21', 'la barbe du vieil homme', t(32, 'Les') + 0.9, scale=1.0), dur=2.2),
    SK.soak(E('G22', 'un kotan au bord de la rivière', t(33, 'Les') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G23', 'la maison chise', t(34, 'Leurs') + 1.0, scale=1.0), dur=2.2),
    SK.soak(E('G24', 'autour du foyer', t(35, 'A') + 1.0, scale=1.0), dur=2.4),
]
END = cue.total + 1.2

G16 = act3.POS['G16']
KEYS = [
    # opens at rest on the drying rack, where act 3 ended
    (0.0, G16[0] + 30, G16[1] - 20, ZF * 1.06),
    (0.6, G16[0] + 30, G16[1] - 20, ZF * 1.06, 'drift'),
    # 25-27. up and right to the bark and the loom; a pan from the tree to the loom
    (t(25, 'Les') + 2.3, 25560, -600, ZF, 'go'),
    (t(28, 'Les') - 0.1, 25800, -600, ZF * 1.05, 'drift'),
    # 28. straight down to the boots and the crown
    (t(28, 'Les') + 1.5, 25750, 700, ZF, 'go'),
    (t(29, 'Les') - 0.1, 25790, 690, ZF * 1.05, 'drift'),
    # 29. right, level, the robe; a push up its back panel
    (t(29, 'Les') + 1.5, 27550, 700, ZF, 'go'),
    (t(30, 'Les') - 0.1, 27540, 640, ZF * 1.10, 'drift'),
    # 30-31. up to the two women, a slow push to the older woman's tattoo
    (t(30, 'Les') + 1.5, 27450, -600, ZF, 'go'),
    (t(32, 'Les') - 0.1, 27560, -680, ZF * 1.10, 'drift'),
    # 32. right, level, the old man's profile, held still
    (t(32, 'Les') + 1.4, 29250, -600, ZF, 'go'),
    (t(33, 'Les') - 0.1, 29250, -600, ZF, 'drift'),
    # 33. down to the kotan on the river bend, a slow push
    (t(33, 'Les') + 1.5, 29350, 700, ZF, 'go'),
    (t(34, 'Leurs') - 0.1, 29380, 680, ZF * 1.05, 'drift'),
    # 34. right, level, the half-thatched house
    (t(34, 'Leurs') + 1.5, 31150, 700, ZF, 'go'),
    (t(35, 'A') - 0.1, 31170, 690, ZF * 1.05, 'drift'),
    # 35-36. up to the family around the hearth, a slow push to the fire
    (t(35, 'A') + 1.5, 31050, -600, ZF, 'go'),
    (END, 31050, -560, ZF * 1.10, 'drift'),
]
KEYS = fit(KEYS)                          # each painting stays in the frame while the camera rests on it
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G17', [(lambda at: write('attus', 88, 0.72, 0.10, at, frac='box'), t(26, 'attus')),
              (lambda at: write('écorce d’orme', 64, 0.72, 0.21, at, frac='box'), t(26, 'rare'))])
chain('G19', [(lambda at: write('protéger des esprits', 62, 0.25, 0.06, at, frac='box'), t(29, 'protéger'))])
chain('G20', [(lambda at: write('rite de', 56, 0.475, 0.10, at, frac='box'), t(30, 'rite')),
              (lambda at: write('passage', 56, 0.475, 0.19, at, frac='box'), t(30, 'rite'))])
chain('G23', [(lambda at: write('chaume', 70, 0.88, 0.12, at, frac='box'), t(34, 'chaume'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
