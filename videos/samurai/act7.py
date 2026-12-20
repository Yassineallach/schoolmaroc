"""Acte 7 : Les ninjas recherchés. Narration clips 70-78, paintings G82-G91. Paintings soak in;
no words in this act.
Camera: Himiko act 1's spread copied literally (tools/plan_act7.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(70, 79))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act7', asset('../tools/plan_act7.py'))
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
    ('G82', "recherchés", t(70, 'Avec'), 150, 0, 1.03),
    ('G83', "les châteaux gardés", t(71, 'Les'), 0, 0, 1.05),
    ('G84', "capturés", t(72, 'L’art'), 150, 0, 1.03),
    ('G85', "les arts martiaux", t(73, 'Les'), 0, 0, 1.05),
    ('G86', "le taïdjoutsou", t(73, 'Ces'), 150, 0, 1.03),
    ('G87', "hors de combat", t(74, 'Tout'), 0, 0, 1.05),
    ('G88', "les armes", t(75, 'Mais'), 150, 0, 1.03),
    ('G89', "les couloirs", t(76, 'Les'), 150, 0, 1.03),
    ('G90', "le makibichi", t(77, 'L’une'), 150, 0, 1.03),
    ('G91', "les cavaliers", t(78, 'Très'), 150, 0, 1.03),
]

ENTRIES = []
L1 = act6.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)


SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
