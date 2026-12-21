"""Acte 17 : Oda Nobounaga. Narration clips 169-176, paintings G208-G218. Paintings soak in;
words only for places, dates and names , written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act17.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(169, 177))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act17', asset('../tools/plan_act17.py'))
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
    ('G208', "Oda Nobunaga", t(169, 'Né'), 150, 0, 1.03),
    ('G209', "l'idiot", t(170, 'Dans'), 150, 0, 1.03),
    ('G210', "avec les enfants", t(170, 'parce'), 150, 0, 1.03),
    ('G211', "le danseur", t(171, 'C’était'), 150, 0, 1.03),
    ('G212', "les armes à feu", t(172, 'Il'), 150, 0, 1.03),
    ('G213', "la conquête", t(173, 'Chef'), 150, 0, 1.03),
    ('G214', "les seigneurs battus", t(173, 'en'), 150, 0, 1.03),
    ('G215', "Akechi Mitsuhide", t(174, 'A'), 150, 0, 1.03),
    ('G216', "Honnō-ji", t(175, 'Il'), 150, 0, 1.03),
    ('G217', "sans issue", t(175, 'Sans'), 150, 0, 1.03),
    ('G218', "le temple brûle", t(176, 'Avant'), 0, 0, 1.05),
]

ENTRIES = []
L1 = act16.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G208', [(lambda at: write('1534', 84, 0.22, 0.14, at, frac='box'), t(169, 'Né') + 3.0)])
chain('G209', [(lambda at: write('Oda Nobounaga', 68, 0.79, 0.12, at, frac='box'), t(170, 'Dans') + 3.3)])
chain('G215', [(lambda at: write('Akétchi Mitsouhidé', 72, 0.64, 0.14, at, frac='box'), t(174, 'A') + 3.0)])
chain('G218', [(lambda at: write('Honnô-dji', 80, 0.34, 0.08, at, frac='box'), t(176, 'Avant') + 3.3)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
