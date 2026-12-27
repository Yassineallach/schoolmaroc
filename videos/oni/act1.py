"""Acte 1 : L'ogre du Japon. Narration clips 1-6, paintings G01-G08. Paintings soak in; one word, « Oni ».
Camera: Himiko act 1's spread copied literally (tools/plan_act1.py), steps lengthened (tools/separate.py), no pull-back."""
import sys
import importlib.util
from vox import *  # noqa: F401,F403
import style as st
import board as BD
import soak as SK
from ta import chainer, level
from soak import nib as write             # only places, dates and names (the user: « use minimum text »)

CLIPS = tuple(range(1, 7))
cue = make_cue(CLIPS)
BD.CW, BD.CH = 2800, 1700
ZF = 1080 / 880                    # the user: « as full screen as possible »

_spec = importlib.util.spec_from_file_location('plan_act1', asset('../tools/plan_act1.py'))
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
    ('G01', 'au-dessus des toits', 0.0, 0, 0, 1.06),
    ('G02', 'plus grand que tout homme', t(2, "'oni") - 0.4, 0, 0, 1.05),
    ('G03', 'rouge ou bleue', t(3, 'Son'), 150, 0, 1.03),
    ('G04', "les dents de l'ogre", t(3, 'et'), 0, 0, 1.05),
    ('G05', 'jamais le même', t(4, 'Le'), 150, 0, 1.03),
    ('G06', 'les peaux', t(5, 'Ses'), 150, 0, 1.03),
    ('G07', 'une force immense', t(6, 'Sa'), -150, 0, 1.03),
    ('G08', 'derrière lui', t(6, 'Partout'), 0, 0, 1.05),
]

ENTRIES = []
KEYS = [(0.0, POS['G01'][0], POS['G01'][1], ZF / SCALE['G01'])]
for i, (code, label, at, dx, dy, zm) in enumerate(SEGS):
    s = SCALE[code]
    x, y = POS[code]
    nxt = SEGS[i + 1][2] - 0.2 if i + 1 < len(SEGS) else END
    if i == 0:
        ENTRIES.append(SK.soak(E(code, label, 0.0, scale=s), dur=3.2))      # the hook
        KEYS.append((nxt, x, y, ZF / s * zm, 'drift'))
        continue
    # short sentences soak in faster, so the painting is whole before the camera leaves
    ENTRIES.append(SK.soak(E(code, label, at + 1.0, scale=s), dur=2.2 if nxt - at > 4.8 else 1.4))
    KEYS.append((at + 1.4, x - dx // 2, y - dy // 2, ZF / s, 'go'))
    KEYS.append((nxt, x + dx // 2, y + dy // 2, ZF / s * zm, 'drift'))
KEYS = level(KEYS, POS, ZF / SCALE['G01'])
BOARD = BD.Board(ENTRIES, end=END, cam=BD.Camera(KEYS))
G, chain = chainer(ENTRIES)
chain('G01', [(lambda at: write('Oni', 180, 0.24, 0.17, at, dur=0.9, frac='box'), t(1, "'oni"))])


SHOTS = [(0.0, BOARD.scene)]


def frame(t):
    return st.make_frame(SHOTS, END, t, CLIPS)


if __name__ == '__main__':
    if sys.argv[1] == 'sheet':
        contact_sheet(frame, [float(x) for x in sys.argv[3:]], sys.argv[2])
