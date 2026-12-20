"""Acte 5 : La fin des samouraïs. Narration clips 45-60, paintings G50-G71. Paintings soak in;
words only for places, dates and names (Sékigahara, 1600, 1854, Méïdji, 1876), written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act5.py), no pull-back; fit keeps
every painting whole in the frame.
The act ends on chapter card II (C02, « Les ninjas »), with no narration.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(45, 61))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act5', asset('../tools/plan_act5.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
_sp = importlib.util.spec_from_file_location('separate', asset('../tools/separate.py'))
_sep = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_sep)
POS = {c: _sep.POS[c] for c in _p.PLAN}        # Himiko's spread, steps lengthened so no neighbour shows at rest
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
CARD = cue.total + 0.6                  # chapter card II after the narration (no voice)
END = CARD + 7.0

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G50', "Sékigahara", t(45, 'Tokougawa'), 0, 0, 1.05),
    ('G51', "la paix d’Édo", t(45, 'nouvelle'), 150, 0, 1.03),
    ('G52', "congédié", t(46, 'Avec'), 150, 0, 1.03),
    ('G53', "le seppoukou", t(47, 'Certains'), 0, 0, 1.05),
    ('G54', "marchand ou policier", t(47, 'D’autres'), 150, 0, 1.03),
    ('G55', "le rônin", t(48, 'Beaucoup'), 150, 0, 1.03),
    ('G56', "les mercenaires", t(49, 'Ils'), 150, 0, 1.03),
    ('G57', "le Japon fermé", t(50, 'Le'), 150, 0, 1.03),
    ('G58', "les navires noirs", t(51, 'Mais'), 150, 0, 1.03),
    ('G59', "les ports ouverts", t(51, 'Sous'), 150, 0, 1.03),
    ('G60', "les nouveautés", t(52, 'Cela'), 150, 0, 1.03),
    ('G61', "l’ancien et le nouveau", t(52, 'Cependant,'), 0, 0, 1.05),
    ('G62', "Meiji", t(53, 'Tous'), 150, 0, 1.03),
    ('G63', "les sabres rendus", t(54, 'La'), 0, 0, 1.05),
    ('G64', "la fin d’une ère", t(55, 'L'), 0, 0, 1.05),
    ('G65', "la propagande", t(56, 'Le'), 150, 0, 1.03),
    ('G66', "la première ligne", t(56, 'afin'), 150, 0, 1.03),
    ('G67', "les sabres des officiers", t(57, 'Pour'), 150, 0, 1.03),
    ('G68', "en série, à la main", t(58, 'Mais'), 150, 0, 1.03),
    ('G69', "les familles", t(59, 'Dans'), 0, 0, 1.05),
    ('G70', "le dojo", t(59, 'Leur'), 150, 0, 1.03),
    ('G71', "la gloire éternelle", t(60, 'La'), 0, 0, 1.05),
    ('C02', 'Les ninjas', CARD, 0, 0, 1.04),
]

ENTRIES = []
L1 = act4.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)


chain('G50', [(lambda at: write('Sékigahara', 84, 0.62, 0.10, at, frac='box'), t(45, 'remporté')),
              (lambda at: write('1600', 84, 0.70, 0.24, at, frac='box'), t(45, 'remporté') + 0.7)])
chain('G58', [(lambda at: write('1854', 84, 0.16, 0.10, at, frac='box'), t(51, 'mille'))])
chain('G62', [(lambda at: write('Méïdji', 84, 0.48, 0.10, at, frac='box'), t(53, 'Meiji,'))])
chain('G63', [(lambda at: write('1876', 84, 0.62, 0.08, at, frac='box'), t(54, 'mille'))])

chain('C02', [(lambda at: write('Les ninjas', 120, 0.25, 0.22, at, frac='box'), CARD + 2.4)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
