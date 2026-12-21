"""Acte 18 : Miyamoto Moussachi. Narration clips 177-190, paintings G219-G234, ending on chapter card IV (C04, « Les rônine »). Paintings soak in;
words only for places, dates and names , written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act18.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(177, 191))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act18', asset('../tools/plan_act18.py'))
_p = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(_p)
_sp = importlib.util.spec_from_file_location('separate', asset('../tools/separate.py'))
_sep = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_sep)
POS = {c: _sep.POS[c] for c in _p.PLAN}        # Himiko's spread, steps lengthened so no neighbour shows at rest
SCALE = {c: s for c, (x, y, s, _) in _p.PLAN.items()}
BD.LAYOUT.update(POS)

t = lambda c, w, n=1: cue(c, w, n)
E = BD.Entry
CARD = cue.total + 0.6                  # chapter card IV after the narration (no voice)
END = CARD + 7.0

# (code, label, when said, drift dx, dy, push)
SEGS = [
    ('G219', "Miyamoto", t(177, 'Né'), 150, 0, 1.03),
    ('G220', "un enfant violent", t(178, 'C’était'), 150, 0, 1.03),
    ('G221', "Arima Kihei", t(179, 'Lorsqu'), 150, 0, 1.03),
    ('G222', "le bâton", t(180, 'Armé'), 150, 0, 1.03),
    ('G223', "Sekigahara", t(181, 'A'), 150, 0, 1.03),
    ('G224', "le voyage", t(182, 'Quelques'), 150, 0, 1.03),
    ('G225', "les écoles", t(182, 'en'), 150, 0, 1.03),
    ('G226', "un nom célèbre", t(183, 'Le'), 150, 0, 1.03),
    ('G227', "les daimyo refusés", t(184, 'Moussachi'), 150, 0, 1.03),
    ('G228', "Ganryū-jima", t(185, 'En'), 150, 0, 1.03),
    ('G229', "l'aviron", t(186, 'Moussachi,'), 150, 0, 1.03),
    ('G230', "jamais vaincu", t(187, 'Moussachi'), 150, 0, 1.03),
    ('G231', "la grotte", t(188, 'Dans'), 150, 0, 1.03),
    ('G232', "le Livre des cinq anneaux", t(188, 'et'), 150, 0, 1.03),
    ('G233', "deux sabres", t(189, 'Dans'), 150, 0, 1.03),
    ('G234', "le plus grand escrimeur", t(190, 'Niyamoto'), 0, 0, 1.05),
    ('C04', "Les rônine", CARD, 0, 0, 1.05),
]

ENTRIES = []
L1 = act17.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G219', [(lambda at: write('Miyamoto', 84, 0.20, 0.12, at, frac='box'), t(177, 'Né') + 3.0)])
chain('G221', [(lambda at: write('Arima Kihéï', 84, 0.32, 0.10, at, frac='box'), t(179, 'Lorsqu') + 3.3)])
chain('G226', [(lambda at: write('Miyamoto Moussachi', 76, 0.28, 0.12, at, frac='box'), t(183, 'Le') + 3.3)])
chain('G228', [(lambda at: write('Gann-ryou-djima', 80, 0.46, 0.10, at, frac='box'), t(185, 'En') + 3.0)])
chain('G229', [(lambda at: write('1612', 84, 0.80, 0.12, at, frac='box'), t(186, 'Moussachi,') + 3.3)])

chain('C04', [(lambda at: write('Les rônine', 120, 0.26, 0.14, at, frac='box'), CARD + 2.4)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
