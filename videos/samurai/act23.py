"""Acte 23 : La fin des sôhei. Narration clips 238-244, paintings G307-G319, ending on chapter card VI (C06). Paintings soak in;
words only for names and dates, written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act23.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18, act19, act20, act21, act22
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(238, 245))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act23', asset('../tools/plan_act23.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
_sp = importlib.util.spec_from_file_location('separate', asset('../tools/separate.py'))
_sep = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_sep)
POS = {c: _sep.POS[c] for c in _p.PLAN}        # Himiko's spread, steps lengthened so no neighbour shows at rest
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
CARD = cue.total + 0.6                  # chapter card VI after the narration (no voice)
END = CARD + 7.0

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G307', 'admirés et craints', t(238, 'Cette'), 150, 0, 1.03),
    ('G308', "les seigneurs s'inquiètent", t(238, 'Les', 2), 150, 0, 1.03),
    ('G309', 'une menace', t(239, 'Il'), 150, 0, 1.03),
    ('G310', 'Nobounaga décide', t(239, 'Le', 2), 150, 0, 1.03),
    ('G311', 'trente mille hommes', t(240, 'Le'), 150, 0, 1.03),
    ('G312', 'les moines vaincus', t(240, 'et', 3), 150, 0, 1.03),
    ('G313', 'le temple en flammes', t(241, 'Des'), 150, 0, 1.03),
    ('G314', 'persécutés', t(242, 'Les'), 150, 0, 1.03),
    ('G315', 'fuir dans les montagnes', t(242, 'Leurs'), 150, 0, 1.03),
    ('G316', 'la victoire de Iéyassou', t(243, 'Avec'), 150, 0, 1.03),
    ('G317', 'les armes interdites', t(243, 'les'), 150, 0, 1.03),
    ('G318', "la fin d'une ère", t(244, 'L’ère'), 150, 0, 1.03),
    ('G319', 'une inspiration', t(244, 'leurs', 2), 150, 0, 1.03),
    ('C06', 'Les armes à feu', CARD, 0, 0, 1.05),
]

ENTRIES = []
L1 = act22.KEYS[-1]
KEYS = [(0.0, L1[1], L1[2], L1[3]), (0.6, L1[1], L1[2], L1[3], 'drift')]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    first = i == 0
    s = SCALE[code]
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    # short clips soak in faster, so the painting is whole before the camera leaves
    ENTRIES.append(SK.soak(E(code, label, at + (1.8 if first else 1.0), scale=s), dur=2.2 if nxt - at > 4.8 else 1.4))
    KEYS.append((at + (2.3 if first else 1.4), x - dx // 2, y - dy // 2, ZF / s, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF / s * zm, 'drift'))
KEYS = fit(KEYS, scales=SCALE)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES + act19.ENTRIES + act20.ENTRIES + act21.ENTRIES + act22.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G310', [(lambda at: write('Oda Nobounaga', 78, 0.26, 0.15, at, frac='box'), t(239, 'Le', 2) + 1.5)])
chain('G311', [(lambda at: write('1571', 92, 0.13, 0.15, at, frac='box'), t(240, 'Le') + 2.3),
               (lambda at: write('Ènryakou-dji', 60, 0.36, 0.2, at, frac='box'), t(240, 'Ènryakou') - 0.8)])
chain('G314', [(lambda at: write('Toyotomi Hidéyochi', 64, 0.32, 0.11, at, frac='box'), t(242, 'Toyotomi') - 1.0)])
chain('G316', [(lambda at: write('Sékigahara', 88, 0.2, 0.14, at, frac='box'), t(243, 'Sékigahara,')),
               (lambda at: write('1600', 80, 0.2, 0.25, at, frac='box'), t(243, 'mille') + 0.5)])

chain('C06', [(lambda at: write('Les armes à feu', 96, 0.27, 0.16, at, frac='box'), CARD + 2.4)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
