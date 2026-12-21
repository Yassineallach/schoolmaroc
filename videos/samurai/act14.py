"""Acte 14 : Kusunoki et Tomoe. Narration clips 134-143, paintings G161-G174. Paintings soak in;
words only for places, dates and names , written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act14.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(134, 144))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act14', asset('../tools/plan_act14.py'))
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
    ('G161', "Kusunoki Masashige", t(134, 'Kousounoki'), 150, 0, 1.03),
    ('G162', "la guerre civile", t(135, 'Entre'), 150, 0, 1.03),
    ('G163', "défendre l’empereur", t(136, 'Kousounoki'), 150, 0, 1.03),
    ('G164', "Takauji sur Kyôto", t(137, 'En'), 150, 0, 1.03),
    ('G165', "le conseil refusé", t(137, 'Kousounoki'), 150, 0, 1.03),
    ('G166', "Minatogawa", t(138, 'Cousounoki'), 150, 0, 1.03),
    ('G167', "le dernier moment", t(139, 'Kousounoki'), 150, 0, 1.03),
    ('G168', "symbole de loyauté", t(139, 'Fidèle'), 150, 0, 1.03),
    ('G169', "Tomoe", t(140, 'Tomoé'), 150, 0, 1.03),
    ('G170', "entraînée enfant", t(140, 'Dès'), 150, 0, 1.03),
    ('G171', "beauté et danger", t(141, 'Outre'), 150, 0, 1.03),
    ('G172', "au plus dangereux", t(142, 'Elle'), 150, 0, 1.03),
    ('G173', "au côté de son mari", t(143, 'Sa'), 150, 0, 1.03),
    ('G174', "nonne", t(143, 'D', 2), 0, 0, 1.05),
]

ENTRIES = []
L1 = act13.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G161', [(lambda at: write('Kousounoki Masachigué', 76, 0.24, 0.14, at, frac='box'), t(134, 'Kousounoki') + 3.3)])
chain('G164', [(lambda at: write('1336', 84, 0.18, 0.12, at, frac='box'), t(137, 'En') + 3.3),
              (lambda at: write('Kyôto', 84, 0.56, 0.12, at, frac='box'), t(137, 'Kyôto') + 1.2)])
chain('G166', [(lambda at: write('Minatogawa', 84, 0.34, 0.12, at, frac='box'), t(138, 'Cousounoki') + 3.3)])
chain('G169', [(lambda at: write('Tomoé', 84, 0.16, 0.14, at, frac='box'), t(140, 'Tomoé') + 3.3)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
