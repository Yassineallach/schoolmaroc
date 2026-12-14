"""Acte 9 : Le shogunat et le monopole des Matsumae. Narration clips 78-90. Paintings soak in, words
are written with the nib in cursive. Every painting matches the narration it sits under and none is
held for long (the user). The camera follows acts 3, 4 and 6-8: a meander on two rows, each painting
straight above or below its neighbour, level steps between, always moving right; no pull-back.
Each painting stays whole in the frame while the camera rests on it (fit).

 78. « …cent cinquante ans de guerre civile »: right, level, the battle under the burning castle;
 79. « En 1600… Tokugawa Ieyasu… rivaux »: up to the lords kneeling before him; « 1600 », « Tokugawa » (the cursive I reads as J);
 79. « …établissant un shogunat… 250 années »: right, level, the shogun on his dais;
 80. « En 1606… un château à la pointe sud d'Hokkaido »: down to the building site; « 1606 »;
 80. « …confié au clan Matsumae… la frontière »: right, level, the lord on the wall; « Matsumae »;
 81-82. « …le monopole du commerce avec Ezo »: up to the scroll handed over; « monopole »;
 83. « …choisir librement avec quels daimyōs »: right, level, the chief choosing his ship;
 83-84. « …privés… monopole inique »: down to the single ship and the waiting line;
 84. « …comptoirs… dépouillaient les autochtones »: right, level, the post and the shove;
 85. « …tarifs exorbitants »: up to the scale;
 86. « …quantités croissantes de poissons et d'animaux »: right, level, the piles on the bank;
 86. « …l'environnement… bouleversé »: down to the stumps and the empty river;
 87. « …pas un seul ourson pour l'iomante »: right, level, the empty cage;
 88. « …années 1630… de l'or »: up to the gold panners; « années 1630 », « de l’or »;
 88. « …plus loin qu'aucun étranger »: right, level, the miners into the forest;
 89. « …les chefferies les unes contre les autres »: down to the two bands at the river;
 90. « …dernier grand sursaut de l'indépendance aïnoue »: right, level, the war chief on the rock.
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
import act5
import act6
import act7
import act8
from ta import chainer, fit
from soak import nib as write

CLIPS = tuple(range(78, 91))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

POS = {'G50': (63650, 700), 'G51': (63550, -600), 'G52': (65350, -600), 'G53': (65450, 700),
       'G54': (67250, 700), 'G55': (67150, -600), 'G56': (68950, -600), 'G57': (69050, 700),
       'G58': (70850, 700), 'G59': (70750, -600), 'G60': (72550, -600), 'G61': (72650, 700),
       'G62': (74450, 700), 'G63': (74350, -600), 'G64': (76150, -600), 'G65': (76250, 700),
       'G66': (78050, 700)}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END = cue.total + 1.2

# (code, label, when said, drift: dx, dy, zoom factor) — one painting per stretch of narration
SEGS = [
    ('G50', 'la guerre civile', t(78, 'Au'), 140, 0, 1.04),
    ('G51', 'Tokugawa victorieux', t(79, 'En'), -60, 0, 1.05),
    ('G52', 'le shogun', t(79, 'établissant'), 0, -20, 1.06),
    ('G53', 'le château de 1606', t(80, 'En'), 140, 0, 1.04),
    ('G54', 'la frontière du nord', t(80, 'confié'), 140, 0, 1.04),
    ('G55', 'le monopole', t(81, 'Dans'), -40, 0, 1.05),
    ('G56', 'choisir son navire', t(83, 'Leur'), 140, 0, 1.04),
    ('G57', 'un seul acheteur', t(83, 'privilège'), 120, 0, 1.04),
    ('G58', 'le comptoir', t(84, 'Les'), 0, 20, 1.05),
    ('G59', 'la balance', t(85, 'Si'), 120, 0, 1.04),
    ('G60', 'chasser pour vendre', t(86, 'Pour'), 120, 0, 1.04),
    ('G61', 'une terre vidée', t(86, 'mis'), 60, 20, 1.05),
    ('G62', 'la cage vide', t(87, 'Un'), 0, 0, 1.06),
    ('G63', "l'or", t(88, 'La'), 120, 0, 1.04),
    ('G64', 'les mineurs', t(88, 'attirant'), 140, 0, 1.04),
    ('G65', 'chef contre chef', t(89, 'Avec'), 0, 0, 1.05),
    ('G66', 'le dernier soulèvement', t(90, 'Le'), 0, -30, 1.06),
]

ENTRIES = []
L8 = act8.KEYS[-1]
KEYS = [(0.0, L8[1], L8[2], L8[3]), (0.6, L8[1], L8[2], L8[3], 'drift')]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    first = i == 0
    ENTRIES.append(SK.soak(E(code, label, at + (1.8 if first else 1.0), scale=1.0), dur=2.2))
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    KEYS.append((at + (2.3 if first else 1.4), x - dx // 2, y - dy // 2, ZF, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF * zm, 'drift'))
KEYS = fit(KEYS)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES
                 + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G51', [(lambda at: write('1600', 80, 0.84, 0.10, at, frac='box'), t(79, 'cent,')),
              (lambda at: write('Tokugawa', 72, 0.82, 0.20, at, frac='box'), t(79, 'Tokugawa'))])
chain('G53', [(lambda at: write('1606', 80, 0.50, 0.08, at, frac='box'), t(80, 'six,'))])
chain('G54', [(lambda at: write('Matsumae', 80, 0.62, 0.10, at, frac='box'), t(80, 'Matsumae,'))])
chain('G55', [(lambda at: write('monopole', 80, 0.22, 0.14, at, frac='box'), t(81, 'monopole'))])
chain('G63', [(lambda at: write('années 1630', 70, 0.30, 0.07, at, frac='box'), t(88, '1630,')),
              (lambda at: write('de l’or', 70, 0.70, 0.07, at, frac='box'), t(88, "'or"))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
