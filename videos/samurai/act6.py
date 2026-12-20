"""Acte 6 : Le monde des ombres. Narration clips 61-69, paintings G72-G81. Paintings soak in;
words only for places, dates and names (12e siècle), written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act6.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(61, 70))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act6', asset('../tools/plan_act6.py'))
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
    ('G72', "les champs de bataille", t(61, 'Dans'), 150, 0, 1.03),
    ('G73', "un monde d’ombres", t(62, 'Mais'), 150, 0, 1.03),
    ('G74', "les guerriers de l’ombre", t(63, 'Ces'), 0, 0, 1.05),
    ('G75', "une origine obscure", t(64, 'L’origine'), 150, 0, 1.03),
    ('G76', "chinobi", t(65, 'Le'), 0, 0, 1.05),
    ('G77', "des espions", t(66, 'Au'), 150, 0, 1.03),
    ('G78', "des gens ordinaires", t(66, 'Ils'), 150, 0, 1.03),
    ('G79', "les déguisements", t(67, 'Beaucoup'), 150, 0, 1.03),
    ('G80', "vêtu de noir", t(68, 'Après'), 150, 0, 1.03),
    ('G81', "toute une vie", t(69, 'Certains'), 0, 0, 1.05),
]

ENTRIES = []
L1 = act5.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G75', [(lambda at: write('12e siècle', 84, 0.22, 0.12, at, frac='box'), t(64, 'douzième'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
