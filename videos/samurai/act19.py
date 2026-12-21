"""Acte 19 : Les hommes-vagues. Narration clips 191-203, paintings G235-G251. Paintings soak in;
no words: the act has no place, date or name.
Camera: Himiko act 1's spread copied literally (tools/plan_act19.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18
from ta import fit

CLIPS = tuple(range(191, 204))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act19', asset('../tools/plan_act19.py'))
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
    ('G235', "au service du seigneur", t(191, 'La'), 150, 0, 1.03),
    ('G236', "la bataille", t(192, 'En'), 150, 0, 1.03),
    ('G237', "la paix", t(193, 'Mais'), 150, 0, 1.03),
    ('G238', "la rizière", t(194, 'Les'), 150, 0, 1.03),
    ('G239', "congédié", t(194, 'Mais,'), 150, 0, 1.03),
    ('G240', "la dignité", t(195, 'Beaucoup'), 150, 0, 1.03),
    ('G241', "le commerce", t(196, 'D'), 150, 0, 1.03),
    ('G242', "l'art du sabre", t(196, 'ou'), 150, 0, 1.03),
    ('G243', "la croisée des chemins", t(197, 'Mais'), 150, 0, 1.03),
    ('G244', "le garde du corps", t(198, 'Les'), 150, 0, 1.03),
    ('G245', "les hommes-vagues", t(199, 'On'), 150, 0, 1.03),
    ('G246', "deux sabres", t(200, 'Les'), 150, 0, 1.03),
    ('G247', "méprisé", t(201, 'En'), 150, 0, 1.03),
    ('G248', "la boue", t(201, 'La', 2), 150, 0, 1.03),
    ('G249', "pas de travail", t(202, 'Pour'), 150, 0, 1.03),
    ('G250', "le prêteur sur gages", t(202, 'Beaucoup,'), 150, 0, 1.03),
    ('G251', "sous le pont", t(203, 'Être'), 0, 0, 1.05),
]

ENTRIES = []
L1 = act18.KEYS[-1]
KEYS = [(0.0, L1[1], L1[2], L1[3]), (0.6, L1[1], L1[2], L1[3], 'drift')]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    first = i == 0
    s = SCALE[code]
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    # the two short clips (3 s) soak in faster, so the painting is whole before the camera leaves
    ENTRIES.append(SK.soak(E(code, label, at + (1.8 if first else 1.0), scale=s), dur=2.2 if nxt - at > 3.6 else 1.4))
    KEYS.append((at + (2.3 if first else 1.4), x - dx // 2, y - dy // 2, ZF / s, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF / s * zm, 'drift'))
KEYS = fit(KEYS, scales=SCALE)
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES, end=END, cam=BD.Camera(KEYS))
SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
