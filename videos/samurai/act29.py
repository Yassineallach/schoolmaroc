"""Acte 29 : La fin des deux rivaux. Narration clips 303-311, paintings G409-G420. Paintings soak in;
words only for names and dates, written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act29.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18, act19, act20, act21, act22, act23, act24, act25, act26, act27, act28
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(303, 312))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act29', asset('../tools/plan_act29.py'))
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
    ('G409', 'la dernière victoire', t(303, 'Cette'), 150, 0, 1.03),
    ('G410', 'retour au camp', t(303, 'Oda') + 0.7, 150, 0, 1.03),
    ('G411', 'le siège vide', t(303, 'où'), 150, 0, 1.03),
    ('G412', 'la maladie', t(304, 'mort'), 150, 0, 1.03),
    ('G413', 'le tireur embusqué', t(304, 'suggèrent') + 0.8, 150, 0, 1.03),
    ('G414', 'le rival pleure', t(305, 'Kènchine') - 0.6, 150, 0, 1.03),
    ('G415', "rien ne l'arrête", t(306, 'le') - 0.6, 150, 0, 1.03),
    ('G416', 'la rivière Tédori', t(307, 'Kènchine'), 150, 0, 1.03),
    ('G417', 'victoire à la rivière', t(308, 'Malgré'), 150, 0, 1.03),
    ('G418', 'la dernière neige', t(309, 'Ouésougui'), 150, 0, 1.03),
    ('G419', 'héroïque et tragique', t(310, 'de') - 0.4, 150, 0, 1.03),
    ('G420', 'dans une autre vie', t(311, 'Ces'), 0, 0, 1.05),
]

ENTRIES = []
L1 = act28.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES + act19.ENTRIES + act20.ENTRIES + act21.ENTRIES + act22.ENTRIES + act23.ENTRIES + act24.ENTRIES + act25.ENTRIES + act26.ENTRIES + act27.ENTRIES + act28.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G416', [(lambda at: write('Tédori', 88, 0.47, 0.13, at, frac='box'), t(307, 'mille', 2) - 0.4)])
chain('G418', [(lambda at: write('1578', 96, 0.24, 0.2, at, frac='box'), t(309, 'mille'))])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
