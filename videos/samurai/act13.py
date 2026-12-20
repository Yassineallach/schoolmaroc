"""Acte 13 : Yoshitsune. Narration clips 127-133, paintings G151-G160. Paintings soak in;
words only for places, dates and names , written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act13.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(127, 134))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act13', asset('../tools/plan_act13.py'))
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
    ('G151', "l’élite", t(127, 'Les'), 150, 0, 1.03),
    ('G152', "certains se distinguent", t(128, 'Mais,'), 150, 0, 1.03),
    ('G153', "Minamoto no Yoshitsune", t(129, 'Minamoto'), 150, 0, 1.03),
    ('G154', "Minamoto contre Taira", t(129, 'la'), 150, 0, 1.03),
    ('G155', "la rébellion manquée", t(130, 'Après'), 150, 0, 1.03),
    ('G156', "Kurama-dera", t(131, 'L'), 150, 0, 1.03),
    ('G157', "échapper aux moines", t(132, 'Selon'), 150, 0, 1.03),
    ('G158', "le tengu", t(132, 'où'), 150, 0, 1.03),
    ('G159', "Dan-no-ura", t(133, 'Devenue'), 150, 0, 1.03),
    ('G160', "Kamakura", t(133, 'ouvrant'), 0, 0, 1.05),
]

ENTRIES = []
L1 = act12.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G153', [(lambda at: write('Yochitsoune', 84, 0.30, 0.12, at, frac='box'), t(129, 'Minamoto') + 3.3)])
chain('G156', [(lambda at: write('Kourama-déra', 84, 0.26, 0.12, at, frac='box'), t(131, 'Kourama'))])
chain('G160', [(lambda at: write('Kamakoura', 84, 0.36, 0.12, at, frac='box'), t(133, 'ouvrant') + 3.3)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
