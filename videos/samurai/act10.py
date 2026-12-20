"""Acte 10 : Kounoïtchi, Iga et Kôga. Narration clips 101-108, paintings G117-G128. Paintings soak in;
words only for places, dates and names (Iga, Ômi), written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act10.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(101, 109))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act10', asset('../tools/plan_act10.py'))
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
    ('G117', "les kounoïtchi", t(101, 'Il'), 150, 0, 1.03),
    ('G118', "cuisinières", t(101, 'Leur'), 150, 0, 1.03),
    ('G119', "danseuses", t(102, 'D'), 150, 0, 1.03),
    ('G120', "ninjutsu", t(103, 'Les'), 150, 0, 1.03),
    ('G121', "la terreur", t(103, 'Beaucoup'), 150, 0, 1.03),
    ('G122', "des familles", t(104, 'Pendant'), 150, 0, 1.03),
    ('G123', "deux clans", t(104, 'Deux'), 150, 0, 1.03),
    ('G124', "Iga", t(105, 'Le'), 150, 0, 1.03),
    ('G125', "Ômi", t(106, 'Le'), 150, 0, 1.03),
    ('G126', "deux terrains", t(107, 'Ces'), 150, 0, 1.03),
    ('G127', "une guerre secrète", t(108, 'Selon'), 150, 0, 1.03),
    ('G128', "ensemble", t(108, 'En'), 150, 0, 1.03),
]

ENTRIES = []
L1 = act9.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G124', [(lambda at: write('Iga', 84, 0.12, 0.10, at, frac='box'), max(t(105, 'province'), t(105, 'Le') + 3.3))])
chain('G125', [(lambda at: write('Ômi', 84, 0.12, 0.10, at, frac='box'), max(t(106, 'province'), t(106, 'Le') + 3.3))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
