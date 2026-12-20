"""Acte 8 : Les armes et l’entraînement. Narration clips 79-90, paintings G92-G104. Paintings soak in;
no words in this act.
Camera: Himiko act 1's spread copied literally (tools/plan_act8.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(79, 91))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act8', asset('../tools/plan_act8.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
_sp = importlib.util.spec_from_file_location('separate', asset('../tools/separate.py'))
_sep = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_sep)
POS = {c: _sep.POS[c] for c in _p.PLAN}        # Himiko's spread, steps lengthened so no neighbour shows at rest
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
END = cue.total + 1.2

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G92', "le kousarigama", t(79, 'Les'), 0, 0, 1.05),
    ('G93', "la portée", t(80, 'Le'), 0, 0, 1.05),
    ('G94', "la chaîne et la faucille", t(81, 'On'), 0, 0, 1.05),
    ('G95', "les tèkko-kagui", t(82, 'Les'), 0, 0, 1.05),
    ('G96', "chourikèn et kounaï", t(83, 'Les'), 150, 0, 1.03),
    ('G97', "en série", t(83, 'On'), 0, 0, 1.05),
    ('G98', "le sabre courbe", t(84, 'Contrairement'), 0, 0, 1.05),
    ('G99', "la cotte de mailles", t(85, 'Nombre'), 0, 0, 1.05),
    ('G100', "la bombe fumigène", t(86, 'En'), 150, 0, 1.03),
    ('G101', "dès l’enfance", t(87, 'L’entraînement'), 150, 0, 1.03),
    ('G102', "la survie", t(88, 'Il'), 150, 0, 1.03),
    ('G103', "les accents", t(89, 'Pour'), 150, 0, 1.03),
    ('G104', "poudre et poisons", t(90, 'L’usage'), 150, 0, 1.03),
]

ENTRIES = []
L1 = act7.KEYS[-1]
KEYS = [(0.0, L1[1], L1[2], L1[3]), (0.6, L1[1], L1[2], L1[3], 'drift')]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    first = i == 0
    s = SCALE[code]
    ENTRIES.append(SK.soak(E(code, label, at + (1.8 if first else 1.0), scale=s), dur=2.2))
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    KEYS.append((at + (2.3 if first else 1.4), x - dx // 2, y - dy // 2, ZF / s, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF / s * zm, 'drift'))
KEYS = fit(KEYS, scales=SCALE)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)


SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
