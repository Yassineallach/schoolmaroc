"""Acte 4 : L'armure et le bouchidô. Narration clips 31-44, one painting per clip (G36-G49).
Paintings soak in; no words (only places, dates and names, and this act has none).
Camera: Himiko act 1's spread copied literally (tools/plan_act4.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3
from ta import chainer, fit

CLIPS = tuple(range(31, 45))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act4', asset('../tools/plan_act4.py'))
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
    ('G36', "l'armure", t(31, 'L'), 150, 0, 1.03),
    ('G37', "léger et libre", t(32, 'Les'), 150, 0, 1.03),
    ('G38', "les casques", t(33, 'Les'), 0, 0, 1.05),
    ('G39', "terrifier", t(34, 'Certaines'), 0, 0, 1.05),
    ('G40', "la famine", t(35, 'Durant'), 150, 0, 1.03),
    ('G41', "le seigneur inquiet", t(36, 'De'), 150, 0, 1.03),
    ('G42', "le code écrit", t(37, 'Au'), 150, 0, 1.03),
    ('G43', "bouddhisme et shintô", t(38, 'Ce'), 150, 0, 1.03),
    ('G44', "la compassion", t(39, 'Le'), 150, 0, 1.03),
    ('G45', "le pinceau", t(40, 'Le'), 150, 0, 1.03),
    ('G46', "le nom demeure", t(41, 'Pour'), 150, 0, 1.03),
    ('G47', "le cerisier", t(42, 'Le'), 0, 0, 1.05),
    ('G48', "servir", t(43, 'Ainsi'), 150, 0, 1.03),
    ('G49', "la trahison", t(44, 'Bien'), 150, 0, 1.03),
]

ENTRIES = []
L1 = act3.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)


SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
