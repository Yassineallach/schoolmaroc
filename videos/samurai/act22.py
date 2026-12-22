"""Acte 22 : Saints ou ennemis. Narration clips 228-237, paintings G290-G306. Paintings soak in;
words only for names and dates, written with the nib.
Camera: Himiko act 1's spread copied literally (tools/plan_act22.py), no pull-back; fit keeps
every painting whole in the frame.
"""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
import act1, act2, act3, act4, act5, act6, act7, act8, act9, act10, act11, act12, act13, act14, act15, act16, act17, act18, act19, act20, act21
from ta import chainer, fit
from soak import nib as write             # only places, dates and names

CLIPS = tuple(range(228, 238))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = act1.ZF

_spec = importlib.util.spec_from_file_location('plan_act22', asset('../tools/plan_act22.py'))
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
    ('G290', 'aimés des pauvres', t(228, 'Les'), 150, 0, 1.03),
    ('G291', 'les maîtres détestés', t(228, 'La'), 150, 0, 1.03),
    ('G292', 'les rebelles', t(229, 'Ils'), 150, 0, 1.03),
    ('G293', 'des hommes saints', t(230, 'Pour'), 150, 0, 1.03),
    ('G294', 'de dangereux ennemis', t(230, 'tandis'), 150, 0, 1.03),
    ('G295', 'temple contre temple', t(231, 'entre'), 150, 0, 1.03),
    ('G296', 'un seigneur demande', t(231, 'lorsque'), 150, 0, 1.03),
    ('G297', "l'or du temple", t(232, 'Les'), 150, 0, 1.03),
    ('G298', 'moine contre moine', t(232, 'nombreux'), 150, 0, 1.03),
    ('G299', 'facile à reconnaître', t(233, 'Il'), 150, 0, 1.03),
    ('G300', 'armure et chapelet', t(233, 'Son'), 150, 0, 1.03),
    ('G301', 'la cagoule blanche', t(234, 'Parfois,'), 150, 0, 1.03),
    ('G302', 'diverses armes', t(235, 'Les'), 150, 0, 1.03),
    ('G303', 'la naginata', t(235, 'célèbres'), 150, 0, 1.03),
    ('G304', 'la foi', t(236, 'Outre'), 150, 0, 1.03),
    ('G305', "jusqu'à la mort", t(236, 'commettant'), 150, 0, 1.03),
    ('G306', 'moines et chevaliers', t(237, 'conduit'), 0, 0, 1.05),
]

ENTRIES = []
L1 = act21.KEYS[-1]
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
BOARD = BD.Board(ENTRIES, before=act1.ENTRIES + act2.ENTRIES + act3.ENTRIES + act4.ENTRIES + act5.ENTRIES + act6.ENTRIES + act7.ENTRIES + act8.ENTRIES + act9.ENTRIES + act10.ENTRIES + act11.ENTRIES + act12.ENTRIES + act13.ENTRIES + act14.ENTRIES + act15.ENTRIES + act16.ENTRIES + act17.ENTRIES + act18.ENTRIES + act19.ENTRIES + act20.ENTRIES + act21.ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)

chain('G295', [(lambda at: write('12e siècle', 84, 0.17, 0.17, at, frac='box'), t(231, 'entre') + 2.4)])

SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
