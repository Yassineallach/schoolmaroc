"""Acte 11 : Hattori Hannzô. Narration clips 109-118, paintings G129-G140. Paintings soak in;
words only for places, dates and names , written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act11.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(109, 119))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act11', asset('../tools/plan_act11.py'))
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
    ('G129', "Hattori Hannzô", t(109, 'Avec'), 0, 0, 1.05),
    ('G130', "Mikawa", t(110, 'Hattori'), 150, 0, 1.03),
    ('G132', "au service d’Ieyasu", t(111, 'À'), 150, 0, 1.03),
    ('G133', "le démon", t(112, 'sa'), 150, 0, 1.03),
    ('G134', "les otages", t(113, 'L’une'), 150, 0, 1.03),
    ('G135', "la traversée d’Iga", t(114, 'En'), 150, 0, 1.03),
    ('G136', "la paix", t(115, 'Avec'), 150, 0, 1.03),
    ('G137', "les secrets", t(116, 'Ces'), 150, 0, 1.03),
    ('G138', "Yoshimune", t(117, 'Pour'), 150, 0, 1.03),
    ('G139', "une organisation secrète", t(118, 'L'), 150, 0, 1.03),
    ('G140', "espionner", t(118, 'Son', 2), 150, 0, 1.03),
]

ENTRIES = []
L1 = act10.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G135', [(lambda at: write('1582', 84, 0.60, 0.10, at, frac='box'), t(114, 'En') + 3.3)])
chain('G129', [(lambda at: write('Hattori Hannzô', 84, 0.14, 0.16, at, frac='box'), t(109, 'Hattori'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
